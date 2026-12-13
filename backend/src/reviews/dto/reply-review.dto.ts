import { IsString, MaxLength } from 'class-validator';

/** Chủ studio trả lời 1 đánh giá. Gửi chuỗi rỗng "" để xoá câu trả lời. */
export class ReplyReviewDto {
  @IsString()
  @MaxLength(1000, { message: 'Câu trả lời tối đa 1000 ký tự' })
  reply: string;
}
