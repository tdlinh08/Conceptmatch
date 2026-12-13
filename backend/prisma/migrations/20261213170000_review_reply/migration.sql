-- CHỦ STUDIO TRẢ LỜI ĐÁNH GIÁ (13/12/2026)

-- AlterEnum: thông báo cho khách khi studio trả lời
ALTER TYPE "NotificationType" ADD VALUE 'review_reply';

-- AlterTable
ALTER TABLE "reviews" ADD COLUMN "owner_reply" VARCHAR(1000),
ADD COLUMN "owner_replied_at" TIMESTAMP(3);
