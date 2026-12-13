import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { ScheduleModule } from '@nestjs/schedule';
import { PushModule } from './push/push.module';
import { APP_GUARD } from '@nestjs/core';
import { AppController } from './app.controller';
import { AppService } from './app.service';
import { PrismaModule } from './prisma/prisma.module';
import { AuthModule } from './auth/auth.module';
import { StudiosModule } from './studios/studios.module';
import { BookingsModule } from './bookings/bookings.module';
import { ReviewsModule } from './reviews/reviews.module';
import { AiModule } from './ai/ai.module';
import { AdminModule } from './admin/admin.module';
import { ConversationsModule } from './conversations/conversations.module';
import { FavoritesModule } from './favorites/favorites.module';
import { UsersModule } from './users/users.module';
import { NotificationsModule } from './notifications/notifications.module';
import { GeocodeModule } from './geocode/geocode.module';
import { StatsModule } from './stats/stats.module';
import { ReportsModule } from './reports/reports.module';
import { RealtimeModule } from './realtime/realtime.module';
import { MailModule } from './mail/mail.module';
import { JwtAuthGuard } from './auth/guards/jwt-auth.guard';
import { RolesGuard } from './auth/guards/roles.guard';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    // Bật @Cron cho các job định kỳ (tự huỷ đơn quá hạn, nhắc lịch) — 28/11/2026
    ScheduleModule.forRoot(),
    PrismaModule,
    AuthModule,
    StudiosModule,
    BookingsModule,
    ReviewsModule,
    AiModule,
    AdminModule,
    ConversationsModule,
    FavoritesModule,
    UsersModule,
    NotificationsModule,
    GeocodeModule,
    StatsModule,
    ReportsModule,
    MailModule,
    RealtimeModule,
    PushModule, // thông báo đẩy Firebase (28/11/2026)
  ],
  controllers: [AppController],
  providers: [
    AppService,
    // Áp dụng cho MỌI route trong toàn app. Route nào muốn public thì gắn
    // @Public() (xem auth/decorators/public.decorator.ts), ví dụ các route
    // /auth/register, /auth/login, và sau này là GET /studios (xem công khai).
    { provide: APP_GUARD, useClass: JwtAuthGuard },
    { provide: APP_GUARD, useClass: RolesGuard },
  ],
})
export class AppModule {}
