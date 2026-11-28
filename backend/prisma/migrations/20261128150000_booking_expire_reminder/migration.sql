-- TỰ HUỶ ĐƠN CHỜ QUÁ HẠN + NHẮC LỊCH (28/11/2026)

-- AlterEnum: trạng thái đơn hết hạn xác nhận
ALTER TYPE "BookingStatus" ADD VALUE 'expired';

-- AlterEnum: hai loại thông báo mới
ALTER TYPE "NotificationType" ADD VALUE 'booking_expired';
ALTER TYPE "NotificationType" ADD VALUE 'booking_reminder';

-- AlterTable: đánh dấu đơn đã được nhắc lịch
ALTER TABLE "bookings" ADD COLUMN "reminder_sent_at" TIMESTAMP(3);

-- Index cho 2 truy vấn định kỳ (lọc theo trạng thái + giờ chụp)
CREATE INDEX "bookings_status_start_time_idx" ON "bookings"("status", "start_time");
