import { Module } from '@nestjs/common';
import { BookingsService } from './bookings.service';
import { BookingsController } from './bookings.controller';
import { BookingsScheduler } from './bookings.scheduler';
import { ConversationsModule } from '../conversations/conversations.module';

@Module({
  imports: [ConversationsModule],
  controllers: [BookingsController],
  // BookingsScheduler: job định kỳ tự huỷ đơn chờ quá hạn + nhắc lịch (28/11/2026)
  providers: [BookingsService, BookingsScheduler],
})
export class BookingsModule {}
