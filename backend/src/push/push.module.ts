import { Global, Module } from '@nestjs/common';
import { PushService } from './push.service';
import { DevicesController } from './devices.controller';

// @Global: NotificationsService, ConversationsService gọi PushService mà không cần import module
@Global()
@Module({
  controllers: [DevicesController],
  providers: [PushService],
  exports: [PushService],
})
export class PushModule {}
