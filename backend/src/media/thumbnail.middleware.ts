import type { NextFunction, Request, Response } from 'express';
import { promises as fs } from 'fs';
import { dirname } from 'path';
import sharp from 'sharp';
import { THUMB_WIDTHS, localPathOf, thumbPathOf } from './media.util';

/**
 * ẢNH THU NHỎ THEO YÊU CẦU (28/11/2026)
 *
 * App gọi ảnh kèm tham số độ rộng, ví dụ:  /uploads/studios/abc.jpg?w=480
 *   - Không có ?w  -> trả ảnh gốc như cũ (middleware bỏ qua).
 *   - Có ?w hợp lệ -> thu nhỏ bằng sharp, đổi sang WEBP, lưu vào uploads/.thumbs/<w>/...
 *     Lần sau trả thẳng file đã lưu (không phải xử lý lại).
 *
 * Lợi ích: lưới ảnh / thẻ studio chỉ tải ảnh ~30–60 KB thay vì ảnh gốc vài MB,
 * dùng được cho cả ảnh cũ trong DB mà không cần thêm cột hay chạy lại seed.
 *
 * Chỉ nhận vài độ rộng cố định để không ai có thể bắt máy chủ tạo hàng nghìn bản khác nhau.
 */
const SOURCE_EXT = /\.(jpe?g|png|webp)$/i;
const ONE_WEEK_SECONDS = 7 * 24 * 60 * 60;

export async function thumbnailMiddleware(
  req: Request,
  res: Response,
  next: NextFunction,
) {
  const w = Number(req.query.w);
  if (!req.query.w || !(THUMB_WIDTHS as readonly number[]).includes(w)) {
    return next(); // không xin ảnh nhỏ (hoặc độ rộng lạ) -> ảnh gốc
  }

  // req.path ở đây đã bỏ tiền tố "/uploads" (middleware gắn tại app.use('/uploads', ...))
  const source = localPathOf(`/uploads${decodeURIComponent(req.path)}`);
  if (!source || !SOURCE_EXT.test(source) || source.includes('.thumbs')) {
    return next();
  }

  try {
    const srcStat = await fs.stat(source);
    const target = thumbPathOf(source, w);

    const cached = await fs.stat(target).catch(() => null);
    if (!cached || cached.mtimeMs < srcStat.mtimeMs) {
      await fs.mkdir(dirname(target), { recursive: true });
      // Ghi ra file tạm rồi đổi tên: 2 request cùng lúc không đọc phải file đang ghi dở
      const tmp = `${target}.${process.pid}.${Date.now()}.tmp`;
      await sharp(source, { failOn: 'none' })
        .rotate() // xoay theo EXIF (ảnh chụp điện thoại)
        .resize({ width: w, withoutEnlargement: true })
        .webp({ quality: 78 })
        .toFile(tmp);
      await fs.rename(tmp, target);
    }

    res.setHeader('Cache-Control', `public, max-age=${ONE_WEEK_SECONDS}`);
    res.type('image/webp');
    // dotfiles: 'allow' vì thư mục cache tên ".thumbs" (static mặc định bỏ qua thư mục ẩn)
    return res.sendFile(target, { dotfiles: 'allow' });
  } catch {
    return next(); // ảnh gốc không có / lỗi xử lý -> để static trả 404 hoặc ảnh gốc
  }
}
