import { BookingsScheduler } from './bookings.scheduler';
import type { PrismaService } from '../prisma/prisma.service';
import type { NotificationsService } from '../notifications/notifications.service';
import type { ChatGateway } from '../conversations/chat.gateway';

/** Kiểm thử đơn vị job định kỳ: tự huỷ đơn chờ quá hạn + nhắc lịch (28/11/2026). */
describe('BookingsScheduler', () => {
  const now = new Date('2026-11-28T09:00:00+07:00');

  function setup(rows: unknown[], updateCount = 1) {
    const prisma = {
      booking: {
        findMany: jest.fn().mockResolvedValue(rows),
        updateMany: jest.fn().mockResolvedValue({ count: updateCount }),
      },
    };
    const notifications = { notify: jest.fn().mockResolvedValue(undefined) };
    const gateway = { emitBookingStatusChanged: jest.fn() };
    const scheduler = new BookingsScheduler(
      prisma as unknown as PrismaService,
      notifications as unknown as NotificationsService,
      gateway as unknown as ChatGateway,
    );
    return { prisma, notifications, gateway, scheduler };
  }

  const pending = {
    id: 'b1',
    user_id: 'khach',
    start_time: new Date('2026-11-29T10:00:00+07:00'),
    set: { name: 'Set Vô cực' },
    studio: { name: 'Studio A', owner_id: 'chu', address: '1 Cầu Giấy' },
  };

  describe('expireStalePending', () => {
    it('tìm đơn chờ đã tới giờ chụp HOẶC gửi quá 24 giờ', async () => {
      const { prisma, scheduler } = setup([]);
      await scheduler.expireStalePending(now);
      expect(prisma.booking.findMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: {
            status: 'pending',
            OR: [
              { start_time: { lte: now } },
              {
                created_at: { lte: new Date(now.getTime() - 24 * 3600 * 1000) },
              },
            ],
          },
        }),
      );
    });

    it('chuyển đơn sang expired, báo cho cả khách và chủ studio', async () => {
      const { prisma, notifications, gateway, scheduler } = setup([pending]);
      const n = await scheduler.expireStalePending(now);

      expect(n).toBe(1);
      expect(prisma.booking.updateMany).toHaveBeenCalledWith({
        where: { id: 'b1', status: 'pending' }, // chỉ đổi nếu VẪN đang chờ
        data: expect.objectContaining({ status: 'expired' }) as object,
      });
      expect(notifications.notify).toHaveBeenCalledTimes(2);
      expect(notifications.notify).toHaveBeenNthCalledWith(
        1,
        expect.objectContaining({
          recipientId: 'khach',
          type: 'booking_expired',
        }),
      );
      expect(notifications.notify).toHaveBeenNthCalledWith(
        2,
        expect.objectContaining({
          recipientId: 'chu',
          type: 'booking_expired',
        }),
      );
      expect(gateway.emitBookingStatusChanged).toHaveBeenCalledTimes(2);
    });

    it('bỏ qua đơn mà chủ studio vừa xác nhận đúng lúc job chạy', async () => {
      const { notifications, scheduler } = setup([pending], 0);
      const n = await scheduler.expireStalePending(now);
      expect(n).toBe(0);
      expect(notifications.notify).not.toHaveBeenCalled();
    });

    it('ghi lý do "đã tới giờ chụp" khi giờ bắt đầu đã qua', async () => {
      const late = { ...pending, start_time: new Date(now.getTime() - 60_000) };
      const { prisma, scheduler } = setup([late]);
      await scheduler.expireStalePending(now);
      expect(prisma.booking.updateMany).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            cancel_reason: expect.stringContaining('tới giờ chụp') as string,
          }) as object,
        }),
      );
    });
  });

  describe('sendReminders', () => {
    it('chỉ lấy đơn đã xác nhận, chưa nhắc, giờ chụp trong 24 giờ tới', async () => {
      const { prisma, scheduler } = setup([]);
      await scheduler.sendReminders(now);
      expect(prisma.booking.findMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: {
            status: 'confirmed',
            reminder_sent_at: null,
            start_time: {
              gt: now,
              lte: new Date(now.getTime() + 24 * 3600 * 1000),
            },
          },
        }),
      );
    });

    it('đánh dấu đã nhắc rồi mới gửi 1 thông báo cho khách', async () => {
      const { prisma, notifications, scheduler } = setup([pending]);
      const n = await scheduler.sendReminders(now);
      expect(n).toBe(1);
      expect(prisma.booking.updateMany).toHaveBeenCalledWith({
        where: { id: 'b1', reminder_sent_at: null },
        data: { reminder_sent_at: now },
      });
      expect(notifications.notify).toHaveBeenCalledWith(
        expect.objectContaining({
          recipientId: 'khach',
          type: 'booking_reminder',
          refId: 'b1',
        }),
      );
    });

    it('không nhắc lần 2 nếu đơn đã được lượt chạy khác nhắc', async () => {
      const { notifications, scheduler } = setup([pending], 0);
      expect(await scheduler.sendReminders(now)).toBe(0);
      expect(notifications.notify).not.toHaveBeenCalled();
    });
  });
});
