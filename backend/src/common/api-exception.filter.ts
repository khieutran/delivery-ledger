import { type ArgumentsHost, Catch, type ExceptionFilter, HttpException, Logger } from '@nestjs/common';

const DEFAULT_ERRORS: Record<number, { code: string; message: string }> = {
  400: { code: 'VALIDATION_ERROR', message: 'Dữ liệu không hợp lệ' },
  401: { code: 'UNAUTHENTICATED', message: 'Vui lòng đăng nhập' },
  403: { code: 'FORBIDDEN', message: 'Bạn không có quyền thực hiện thao tác này' },
  404: { code: 'NOT_FOUND', message: 'Không tìm thấy' },
};
const INTERNAL_ERROR = { code: 'INTERNAL_ERROR', message: 'Hệ thống đang gặp sự cố, vui lòng thử lại' };

@Catch()
export class ApiExceptionFilter implements ExceptionFilter {
  private readonly logger = new Logger(ApiExceptionFilter.name);

  catch(exception: unknown, host: ArgumentsHost): void {
    const response = host.switchToHttp().getResponse<{
      status(code: number): { json(body: unknown): unknown };
    }>();

    if (!(exception instanceof HttpException)) {
      this.logger.error(exception instanceof Error ? exception.stack : String(exception));
      response.status(500).json(INTERNAL_ERROR);
      return;
    }

    const status = exception.getStatus();
    const body = exception.getResponse();
    const keepsBody = typeof body === 'object' && ('code' in body || 'database' in body);
    response.status(status).json(keepsBody ? body : (DEFAULT_ERRORS[status] ?? INTERNAL_ERROR));
  }
}
