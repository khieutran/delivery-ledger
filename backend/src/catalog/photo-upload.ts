import type { Readable } from 'node:stream';
import { ApiError } from '../common/api-error';

/** Ảnh mẫu bày trí: JPEG hoặc PNG, tối đa 3 MB (specs/013 R3). */
export const MAX_TEMPLATE_PHOTO_BYTES = 3 * 1024 * 1024;

export type PhotoKind = { contentType: 'image/jpeg'; extension: 'jpg' } | { contentType: 'image/png'; extension: 'png' };

export const photoInvalid = () => new ApiError(400, 'PHOTO_INVALID', 'Ảnh phải là JPEG hoặc PNG');
export const photoTooLarge = () => new ApiError(413, 'PHOTO_TOO_LARGE', 'Ảnh quá 3 MB');

/**
 * Đọc thân nhị phân của request, dừng giữ dữ liệu khi quá giới hạn. Tự đọc thay cho body-parser
 * để lỗi quá cỡ đi qua bộ lọc lỗi chung với mã `PHOTO_TOO_LARGE`.
 */
export async function readPhotoBody(stream: Readable, limit = MAX_TEMPLATE_PHOTO_BYTES): Promise<Buffer> {
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const chunk of stream) {
    const buffer = Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk as string);
    size += buffer.length;
    if (size <= limit) chunks.push(buffer);
  }
  if (size > limit) throw photoTooLarge();
  return Buffer.concat(chunks);
}

/** Kiểu ảnh theo chữ ký file, không tin `Content-Type`; hai bên phải khớp nhau. */
export function detectPhoto(bytes: Buffer, declared: string | undefined): PhotoKind {
  const type = (declared ?? '').split(';')[0].trim().toLowerCase();
  const jpeg =
    bytes.length >= 4 &&
    bytes[0] === 0xff &&
    bytes[1] === 0xd8 &&
    bytes[2] === 0xff &&
    bytes[bytes.length - 2] === 0xff &&
    bytes[bytes.length - 1] === 0xd9;
  const png = bytes.length >= 8 && bytes.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]));
  if (type === 'image/jpeg' && jpeg) return { contentType: 'image/jpeg', extension: 'jpg' };
  if (type === 'image/png' && png) return { contentType: 'image/png', extension: 'png' };
  throw photoInvalid();
}
