import { Injectable, Logger, OnModuleInit } from '@nestjs/common';
import { existsSync, readFileSync } from 'fs';
import { resolve } from 'path';
import { cert, getApps, initializeApp, type App } from 'firebase-admin/app';
import { getMessaging, type Messaging } from 'firebase-admin/messaging';
import { PrismaService } from '../prisma/prisma.service';

/** Mã lỗi Firebase cho biết token đã chết (gỡ app, đăng xuất, token hết hạn) -> xoá khỏi DB. */
const DEAD_TOKEN_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
  'messaging/invalid-argument',
]);

export interface PushPayload {
  title: string;
  body: string;
  /** Dữ liệu kèm theo để app biết mở màn nào khi người dùng bấm thông báo. */
  data?: Record<string, string>;
}

/**
 * THÔNG BÁO ĐẨY QUA FIREBASE CLOUD MESSAGING (28/11/2026)
 *
 * Bổ sung cho thông báo trong app + socket: khi app ĐÃ ĐÓNG hoặc chạy nền,
 * điện thoại vẫn hiện thông báo trên thanh trạng thái.
 *
 * Cấu hình (backend/.env):
 *   FIREBASE_SERVICE_ACCOUNT_PATH=./firebase-service-account.json
 * File khoá lấy ở Firebase Console > Project settings > Service accounts.
 * KHÔNG commit file này (đã có trong .gitignore).
 *
 * Chưa cấu hình -> dịch vụ tự tắt, backend vẫn chạy bình thường (chỉ không có thông báo đẩy).
 */
@Injectable()
export class PushService implements OnModuleInit {
  private readonly logger = new Logger(PushService.name);
  private messaging: Messaging | null = null;

  constructor(private prisma: PrismaService) {}

  onModuleInit() {
    const path = process.env.FIREBASE_SERVICE_ACCOUNT_PATH;
    if (!path) {
      this.logger.warn(
        'Chưa đặt FIREBASE_SERVICE_ACCOUNT_PATH -> tắt thông báo đẩy',
      );
      return;
    }
    const file = resolve(process.cwd(), path);
    if (!existsSync(file)) {
      this.logger.warn(
        `Không thấy file khoá Firebase: ${file} -> tắt thông báo đẩy`,
      );
      return;
    }
    try {
      const account = JSON.parse(readFileSync(file, 'utf8')) as Record<
        string,
        string
      >;
      const app: App =
        getApps()[0] ??
        initializeApp({
          credential: cert({
            projectId: account.project_id,
            clientEmail: account.client_email,
            privateKey: account.private_key,
          }),
        });
      this.messaging = getMessaging(app);
      this.logger.log(
        `Đã bật thông báo đẩy (Firebase project: ${account.project_id})`,
      );
    } catch (e) {
      this.logger.error(
        'File khoá Firebase không hợp lệ -> tắt thông báo đẩy',
        e as Error,
      );
    }
  }

  get enabled(): boolean {
    return this.messaging !== null;
  }

  /** Lưu / cập nhật token của máy đang đăng nhập. Cùng máy đổi tài khoản -> token chuyển chủ. */
  async registerDevice(userId: string, token: string, platform: string) {
    await this.prisma.deviceToken.upsert({
      where: { token },
      create: { user_id: userId, token, platform },
      update: { user_id: userId, platform },
    });
    return { ok: true };
  }

  /** Đăng xuất: xoá token của máy này (chỉ xoá nếu đúng là của người đang gọi). */
  async unregisterDevice(userId: string, token: string) {
    await this.prisma.deviceToken.deleteMany({
      where: { token, user_id: userId },
    });
    return { ok: true };
  }

  /**
   * Gửi tới MỌI máy của 1 người. Không ném lỗi: đẩy thông báo hỏng không được
   * làm hỏng thao tác chính (đặt lịch, nhắn tin…).
   */
  async sendToUser(userId: string, payload: PushPayload): Promise<void> {
    if (!this.messaging) return;
    try {
      const rows = await this.prisma.deviceToken.findMany({
        where: { user_id: userId },
        select: { token: true },
      });
      if (rows.length === 0) return;
      const tokens = rows.map((r) => r.token);

      const res = await this.messaging.sendEachForMulticast({
        tokens,
        notification: { title: payload.title, body: payload.body },
        data: payload.data ?? {},
        android: {
          priority: 'high',
          notification: {
            color: '#514254', // màu tím mận cho biểu tượng nhỏ
          },
        },
        apns: { payload: { aps: { sound: 'default' } } },
      });

      // Dọn token chết để lần sau không gửi lại
      const dead = res.responses
        .map((r, i) =>
          !r.success && DEAD_TOKEN_CODES.has(r.error?.code ?? '')
            ? tokens[i]
            : null,
        )
        .filter((t): t is string => t !== null);
      if (dead.length) {
        await this.prisma.deviceToken.deleteMany({
          where: { token: { in: dead } },
        });
      }
    } catch (e) {
      this.logger.warn(`Gửi thông báo đẩy lỗi: ${(e as Error).message}`);
    }
  }
}
