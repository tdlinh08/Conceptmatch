import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { recomputeStudioRating } from './rating';
import { PrismaService } from '../prisma/prisma.service';
import { NotificationsService } from '../notifications/notifications.service';
import { CreateReviewDto } from './dto/create-review.dto';
import { ReplyReviewDto } from './dto/reply-review.dto';

@Injectable()
export class ReviewsService {
  constructor(
    private prisma: PrismaService,
    private notifications: NotificationsService,
  ) {}

  async create(userId: string, dto: CreateReviewDto) {
    const booking = await this.prisma.booking.findUnique({
      where: { id: dto.booking_id },
      include: { studio: { select: { owner_id: true, name: true } } },
    });
    if (!booking) {
      throw new NotFoundException('Booking không tồn tại');
    }
    if (booking.user_id !== userId) {
      throw new ForbiddenException('Booking này không phải của bạn');
    }
    if (booking.status !== 'completed') {
      throw new ForbiddenException(
        'Booking chưa hoàn thành, không thể đánh giá',
      );
    }

    // Ràng buộc @@unique trên booking_id trong schema đã chặn ở tầng DB,
    // nhưng kiểm tra trước ở đây để trả lỗi rõ ràng hơn (409 thay vì lỗi DB thô).
    const existing = await this.prisma.review.findUnique({
      where: { booking_id: dto.booking_id },
    });
    if (existing) {
      throw new ConflictException('Booking này đã được đánh giá');
    }

    const review = await this.prisma.$transaction(async (tx) => {
      const review = await tx.review.create({
        data: {
          booking_id: dto.booking_id,
          user_id: userId,
          studio_id: booking.studio_id,
          stars: dto.stars,
          comment: dto.comment,
        },
      });

      // Tính lại avg_rating + review_count từ toàn bộ review của studio.
      // Cách này (aggregate lại từ đầu) chậm hơn 1 chút so với cập nhật tăng dần
      // (incremental), nhưng luôn chính xác tuyệt đối, không bao giờ bị lệch số
      // do lỗi cộng dồn — chấp nhận được vì tần suất review thấp hơn nhiều so
      // với booking.
      // (Đánh giá bị admin ẩn không tính — xem src/reviews/rating.ts)
      await recomputeStudioRating(tx, booking.studio_id);

      return review;
    });

    // Báo chủ studio có đánh giá mới
    await this.notifications.notify({
      recipientId: booking.studio.owner_id,
      type: 'review_new',
      title: `Đánh giá mới ${'★'.repeat(dto.stars)}`,
      body: dto.comment?.trim()
        ? `${booking.studio.name}: "${dto.comment.trim().slice(0, 120)}"`
        : `${booking.studio.name} vừa nhận đánh giá ${dto.stars} sao.`,
      refId: booking.id,
    });
    return review;
  }

  /**
   * Chủ studio trả lời 1 đánh giá của studio mình (13/12/2026). Trả lời lại = sửa;
   * chuỗi rỗng = xoá. Lần đầu trả lời có nội dung -> báo khách đã viết đánh giá.
   */
  async reply(reviewId: string, ownerId: string, dto: ReplyReviewDto) {
    const review = await this.prisma.review.findUnique({
      where: { id: reviewId },
      include: { studio: { select: { owner_id: true, name: true } } },
    });
    if (!review) throw new NotFoundException('Đánh giá không tồn tại');
    if (review.studio.owner_id !== ownerId) {
      throw new ForbiddenException('Chỉ chủ studio được trả lời đánh giá này');
    }
    const text = dto.reply.trim();
    const updated = await this.prisma.review.update({
      where: { id: reviewId },
      data: text
        ? { owner_reply: text, owner_replied_at: new Date() }
        : { owner_reply: null, owner_replied_at: null },
      select: { id: true, owner_reply: true, owner_replied_at: true },
    });
    if (text && !review.owner_reply) {
      await this.notifications.notify({
        recipientId: review.user_id,
        type: 'review_reply',
        title: `${review.studio.name} đã trả lời đánh giá của bạn`,
        body: text.length > 120 ? `${text.slice(0, 117)}...` : text,
        refId: review.booking_id,
      });
    }
    return updated;
  }
}
