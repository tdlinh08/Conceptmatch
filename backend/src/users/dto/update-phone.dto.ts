import { Transform } from 'class-transformer';
import { IsString, Matches } from 'class-validator';
import { normalizePhone, VN_PHONE_REGEX } from '../../common/phone';

export class UpdatePhoneDto {
  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? normalizePhone(value) : value,
  )
  @IsString()
  @Matches(VN_PHONE_REGEX, {
    message: 'Số điện thoại không hợp lệ (vd 0901234567)',
  })
  phone: string;
}
