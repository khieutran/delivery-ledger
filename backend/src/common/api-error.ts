import { HttpException } from '@nestjs/common';

/** Lỗi nghiệp vụ trả về client dạng `{ code, message }`. */
export class ApiError extends HttpException {
  constructor(status: number, code: string, message: string) {
    super({ code, message }, status);
  }
}
