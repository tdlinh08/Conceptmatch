import { PushService } from './push.service';
import type { PrismaService } from '../prisma/prisma.service';

/** Kiểm thử đơn vị thông báo đẩy: gửi tới mọi máy + dọn token chết (28/11/2026). */
describe('PushService.sendToUser', () => {
  function setup(
    responses: Array<{ success: boolean; error?: { code: string } }>,
  ) {
    const prisma = {
      deviceToken: {
        findMany: jest
          .fn()
          .mockResolvedValue([{ token: 't1' }, { token: 't2' }]),
        deleteMany: jest.fn().mockResolvedValue({ count: 1 }),
      },
    };
    const messaging = {
      sendEachForMulticast: jest.fn().mockResolvedValue({ responses }),
    };
    const service = new PushService(prisma as unknown as PrismaService);
    // Giả lập Firebase đã cấu hình
    (service as unknown as { messaging: unknown }).messaging = messaging;
    return { prisma, messaging, service };
  }

  it('không làm gì khi chưa cấu hình Firebase', async () => {
    const prisma = { deviceToken: { findMany: jest.fn() } };
    const service = new PushService(prisma as unknown as PrismaService);
    await service.sendToUser('u1', { title: 'a', body: 'b' });
    expect(prisma.deviceToken.findMany).not.toHaveBeenCalled();
  });

  it('gửi tới tất cả token của người nhận, kèm dữ liệu để mở đúng màn', async () => {
    const { messaging, service } = setup([
      { success: true },
      { success: true },
    ]);
    await service.sendToUser('u1', {
      title: 'Đặt lịch mới',
      body: 'Set Vô cực 09:00',
      data: { kind: 'notification', ref_id: 'b1' },
    });
    expect(messaging.sendEachForMulticast).toHaveBeenCalledWith(
      expect.objectContaining({
        tokens: ['t1', 't2'],
        notification: { title: 'Đặt lịch mới', body: 'Set Vô cực 09:00' },
        data: { kind: 'notification', ref_id: 'b1' },
      }),
    );
  });

  it('xoá token đã chết (gỡ app / hết hạn), giữ token còn sống', async () => {
    const { prisma, service } = setup([
      { success: true },
      {
        success: false,
        error: { code: 'messaging/registration-token-not-registered' },
      },
    ]);
    await service.sendToUser('u1', { title: 'a', body: 'b' });
    expect(prisma.deviceToken.deleteMany).toHaveBeenCalledWith({
      where: { token: { in: ['t2'] } },
    });
  });
});
