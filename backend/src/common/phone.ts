/**
 * Số điện thoại Việt Nam (di động hoặc cố định), chấp nhận dạng 0xxxxxxxxx hoặc +84xxxxxxxxx,
 * cho phép dấu cách / chấm / gạch khi nhập. Dùng chung cho DTO đặt lịch và hồ sơ.
 */
export const VN_PHONE_REGEX = /^(\+84|0)\d{9,10}$/;

/** Bỏ dấu cách, chấm, gạch, ngoặc: "090 123.4567" -> "0901234567". */
export function normalizePhone(raw: string): string {
  return raw.replace(/[\s.\-()]/g, '');
}

export function isValidVnPhone(raw: string): boolean {
  return VN_PHONE_REGEX.test(normalizePhone(raw));
}
