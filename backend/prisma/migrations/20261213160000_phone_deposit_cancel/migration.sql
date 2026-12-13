-- SĐT KHÁCH + CỌC MÔ PHỎNG CHUYỂN KHOẢN + TÀI KHOẢN NHẬN CỌC CỦA STUDIO (13/12/2026)

-- CreateEnum: trạng thái cọc
CREATE TYPE "DepositStatus" AS ENUM ('unpaid', 'claimed', 'received');

-- AlterEnum: hai loại thông báo mới
ALTER TYPE "NotificationType" ADD VALUE 'deposit_claimed';
ALTER TYPE "NotificationType" ADD VALUE 'deposit_received';

-- AlterTable: số điện thoại của khách (tự điền lại khi đặt lần sau)
ALTER TABLE "users" ADD COLUMN "phone" VARCHAR(20);

-- AlterTable: SĐT liên hệ + trạng thái cọc của từng đơn
ALTER TABLE "bookings" ADD COLUMN "contact_phone" VARCHAR(20),
ADD COLUMN "deposit_status" "DepositStatus" NOT NULL DEFAULT 'unpaid',
ADD COLUMN "deposit_claimed_at" TIMESTAMP(3),
ADD COLUMN "deposit_received_at" TIMESTAMP(3);

-- AlterTable: tài khoản nhận cọc của studio
ALTER TABLE "studios" ADD COLUMN "bank_code" VARCHAR(20),
ADD COLUMN "bank_account_no" VARCHAR(30),
ADD COLUMN "bank_account_name" VARCHAR(100);
