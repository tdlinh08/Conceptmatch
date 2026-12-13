import { Body, Controller, Delete, HttpCode, Post } from '@nestjs/common';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { PushService } from './push.service';
import { RegisterDeviceDto } from './dto/register-device.dto';

/**
 * Đăng ký / huỷ mã thiết bị nhận thông báo đẩy của người đang đăng nhập (mọi role).
 *   POST   /users/me/devices   { token, platform }   -> sau khi đăng nhập, khi token đổi
 *   DELETE /users/me/devices   { token }             -> trước khi đăng xuất
 */
@Controller('users/me/devices')
export class DevicesController {
  constructor(private push: PushService) {}

  @Post()
  @HttpCode(200)
  register(@CurrentUser('id') userId: string, @Body() dto: RegisterDeviceDto) {
    return this.push.registerDevice(userId, dto.token, dto.platform);
  }

  @Delete()
  @HttpCode(200)
  unregister(@CurrentUser('id') userId: string, @Body('token') token: string) {
    return this.push.unregisterDevice(userId, String(token ?? ''));
  }
}
