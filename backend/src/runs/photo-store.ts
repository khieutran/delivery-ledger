import { Inject, Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { APP_CONFIG, type AppConfig } from '../config/env.validation';

/** Ảnh tới nơi trên đĩa, trong UPLOAD_DIR. Tên file do máy chủ đặt, không lấy từ app. */
@Injectable()
export class PhotoStore {
  constructor(@Inject(APP_CONFIG) private readonly config: AppConfig) {}

  async save(bytes: Buffer, extension: 'jpg' | 'png' = 'jpg'): Promise<string> {
    await mkdir(this.config.uploadDir, { recursive: true });
    const fileName = `${randomUUID()}.${extension}`;
    await writeFile(join(this.config.uploadDir, fileName), bytes, { flag: 'wx' });
    return fileName;
  }

  read(fileName: string): Promise<Buffer> {
    return readFile(join(this.config.uploadDir, fileName));
  }

  async remove(fileName: string): Promise<void> {
    await rm(join(this.config.uploadDir, fileName), { force: true });
  }
}
