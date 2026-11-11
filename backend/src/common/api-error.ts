import { HttpException } from '@nestjs/common';

/** Lỗi nghiệp vụ trả về client dạng `{ code, message }`, kèm trường phụ nếu có (vd. danh sách đơn bị vướng). */
export class ApiError extends HttpException {
  constructor(status: number, code: string, message: string, extra: Record<string, unknown> = {}) {
    super({ ...extra, code, message }, status);
  }
}
