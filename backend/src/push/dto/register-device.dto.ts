import { IsIn, IsNotEmpty, IsString, MaxLength } from 'class-validator';

/** App gửi lên sau khi đăng nhập / khi Firebase cấp token mới. */
export class RegisterDeviceDto {
  @IsString()
  @IsNotEmpty({ message: 'Thiếu mã thiết bị' })
  @MaxLength(512)
  token: string;

  @IsIn(['android', 'ios', 'web'], {
    message: 'platform phải là android, ios hoặc web',
  })
  platform: string;
}
