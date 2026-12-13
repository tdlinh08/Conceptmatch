import {
  canCustomerCancel,
  cancelDeadline,
  transferNote,
} from './bookings.service';

describe('Quy định khách tự huỷ + mã chuyển khoản (13/12/2026)', () => {
  const now = new Date('2026-12-20T09:00:00Z');
  const hoursLater = (h: number) => new Date(now.getTime() + h * 3600_000);

  afterEach(() => delete process.env.CANCEL_MIN_HOURS);

  it('đơn chờ xác nhận: huỷ được tới giờ chụp', () => {
    expect(canCustomerCancel('pending', hoursLater(1), now)).toBe(true);
    expect(canCustomerCancel('pending', hoursLater(-1), now)).toBe(false);
  });

  it('đơn đã xác nhận: chỉ huỷ khi còn >= 24 giờ', () => {
    expect(canCustomerCancel('confirmed', hoursLater(25), now)).toBe(true);
    expect(canCustomerCancel('confirmed', hoursLater(23), now)).toBe(false);
  });

  it('đổi số giờ qua CANCEL_MIN_HOURS', () => {
    process.env.CANCEL_MIN_HOURS = '48';
    expect(canCustomerCancel('confirmed', hoursLater(30), now)).toBe(false);
    expect(cancelDeadline('confirmed', hoursLater(50))).toEqual(hoursLater(2));
  });

  it('trạng thái khác không tự huỷ được', () => {
    for (const s of [
      'checked_in',
      'completed',
      'cancelled',
      'rejected',
      'no_show',
      'expired',
    ] as const) {
      expect(canCustomerCancel(s, hoursLater(100), now)).toBe(false);
    }
  });

  it('mã chuyển khoản: HP + 8 ký tự đầu mã đơn, in hoa', () => {
    expect(transferNote('3f2a9c1b-4d5e-4f60-8a7b-9c0d1e2f3a4b')).toBe(
      'HP3F2A9C1B',
    );
  });
});
