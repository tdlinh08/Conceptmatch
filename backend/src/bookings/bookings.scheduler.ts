import { Injectable, Logger } from '@nestjs/common';
import { Cron, CronExpression } from '@nestjs/schedule';
import { PrismaService } from '../prisma/prisma.service';
import { ChatGateway } from '../conversations/chat.gateway';
import {
  NotificationsService,
  shortTime,
} from '../notifications/notifications.service';

/** Đọc số giờ từ biến môi trường; sai định dạng thì dùng giá trị mặc định. */
function hoursFromEnv(name: string, fallback: number): number {
  const v = Number(process.env[name]);
  return Number.isFinite(v) && v > 0 ? v : fallback;
}

const HOUR_MS = 60 * 60 * 1000;

/**
 * Hai việc chạy định kỳ cho đơn đặt lịch (28/11/2026):
 *
 * 1. Tự huỷ đơn "Chờ xác nhận" quá hạn -> trạng thái "expired".
 *    Đơn chờ vẫn GIỮ khung giờ (chặn người khác đặt trùng), nên đơn bị bỏ quên sẽ
 *    khoá lịch studio vô thời hạn. Một đơn bị coi là quá hạn khi:
 *      - đã tới giờ bắt đầu chụp mà studio chưa xác nhận, HOẶC
 *      - đã gửi quá PENDING_TTL_HOURS giờ (mặc định 24) mà studio chưa phản hồi.
 *
 * 2. Nhắc lịch: đơn "Đã xác nhận" có giờ chụp trong REMINDER_HOURS_BEFORE giờ tới
 *    (mặc định 24) -> gửi 1 thông báo cho khách. Cột reminder_sent_at đảm bảo
 *    mỗi đơn chỉ được nhắc đúng một lần dù job chạy nhiều lần.
 *
 * Cả hai việc đều cập nhật bằng updateMany có điều kiện trạng thái, nên nếu chủ studio
 * vừa xác nhận đúng lúc job chạy thì đơn đó không bị huỷ nhầm (count = 0 -> bỏ qua).
 */
@Injectable()
export class BookingsScheduler {
  private readonly logger = new Logger(BookingsScheduler.name);
  private running = false; // tránh 2 lượt chạy chồng nhau nếu lượt trước chậm

  constructor(
    private prisma: PrismaService,
    private notifications: NotificationsService,
    private chatGateway: ChatGateway,
  ) {}

  @Cron(CronExpression.EVERY_5_MINUTES, { name: 'bookings-housekeeping' })
  async handleCron() {
    if (this.running) return;
    this.running = true;
    try {
      const expired = await this.expireStalePending();
      const reminded = await this.sendReminders();
      if (expired || reminded) {
        this.logger.log(
          `Đã tự huỷ ${expired} đơn quá hạn, gửi ${reminded} lời nhắc lịch`,
        );
      }
    } catch (e) {
      this.logger.error('Job đơn đặt lịch lỗi', e as Error);
    } finally {
      this.running = false;
    }
  }

  /** Tự huỷ đơn chờ quá hạn. Trả về số đơn đã huỷ. */
  async expireStalePending(now = new Date()): Promise<number> {
    const ttlHours = hoursFromEnv('PENDING_TTL_HOURS', 24);
    const createdBefore = new Date(now.getTime() - ttlHours * HOUR_MS);

    const stale = await this.prisma.booking.findMany({
      where: {
        status: 'pending',
        OR: [
          { start_time: { lte: now } },
          { created_at: { lte: createdBefore } },
        ],
      },
      select: {
        id: true,
        user_id: true,
        start_time: true,
        set: { select: { name: true } },
        studio: { select: { name: true, owner_id: true } },
      },
      take: 200, // mỗi lượt xử lý tối đa 200 đơn, phần còn lại để lượt sau
    });

    let count = 0;
    for (const b of stale) {
      const reason =
        b.start_time <= now
          ? 'Đã tới giờ chụp nhưng studio chưa xác nhận'
          : `Studio chưa xác nhận trong ${ttlHours} giờ`;

      const { count: changed } = await this.prisma.booking.updateMany({
        where: { id: b.id, status: 'pending' },
        data: { status: 'expired', cancel_reason: reason },
      });
      if (changed === 0) continue; // studio vừa xử lý xong -> bỏ qua
      count++;

      const when = `${b.set.name} lúc ${shortTime(b.start_time)}`;
      for (const userId of [b.user_id, b.studio.owner_id]) {
        this.chatGateway.emitBookingStatusChanged(userId, {
          booking_id: b.id,
          status: 'expired',
          studio_name: b.studio.name,
        });
      }
      await this.notifications.notify({
        recipientId: b.user_id,
        type: 'booking_expired',
        title: `Lịch tại ${b.studio.name} đã hết hạn`,
        body: `${when}: ${reason.toLowerCase()}, đơn đã tự huỷ. Bạn có thể đặt lại khung giờ khác.`,
        refId: b.id,
      });
      await this.notifications.notify({
        recipientId: b.studio.owner_id,
        type: 'booking_expired',
        title: `Đơn chờ tại ${b.studio.name} đã tự huỷ`,
        body: `${when}: ${reason.toLowerCase()}. Khung giờ đã được mở lại.`,
        refId: b.id,
      });
    }
    return count;
  }

  /** Nhắc khách trước giờ chụp. Trả về số lời nhắc đã gửi. */
  async sendReminders(now = new Date()): Promise<number> {
    const beforeHours = hoursFromEnv('REMINDER_HOURS_BEFORE', 24);
    const until = new Date(now.getTime() + beforeHours * HOUR_MS);

    const due = await this.prisma.booking.findMany({
      where: {
        status: 'confirmed',
        reminder_sent_at: null,
        start_time: { gt: now, lte: until },
      },
      select: {
        id: true,
        user_id: true,
        start_time: true,
        set: { select: { name: true } },
        studio: { select: { name: true, address: true } },
      },
      take: 200,
    });

    let count = 0;
    for (const b of due) {
      // Đánh dấu TRƯỚC khi gửi: nếu 2 lượt chạy song song thì chỉ 1 lượt "giành" được đơn
      const { count: claimed } = await this.prisma.booking.updateMany({
        where: { id: b.id, reminder_sent_at: null },
        data: { reminder_sent_at: now },
      });
      if (claimed === 0) continue;
      count++;

      const hoursLeft = Math.max(
        1,
        Math.round((b.start_time.getTime() - now.getTime()) / HOUR_MS),
      );
      await this.notifications.notify({
        recipientId: b.user_id,
        type: 'booking_reminder',
        title: `Còn khoảng ${hoursLeft} giờ nữa là tới buổi chụp`,
        body: `${b.set.name} tại ${b.studio.name} lúc ${shortTime(b.start_time)}${
          b.studio.address ? `, ${b.studio.address}` : ''
        }. Nhớ đến sớm 10 phút nhé!`,
        refId: b.id,
      });
    }
    return count;
  }
}
