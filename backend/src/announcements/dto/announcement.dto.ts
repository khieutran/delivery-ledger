import { asObject, invalidInput } from '../../common/input';
import type { Announcement } from '../../generated/prisma/client';

/** Tiêu đề 1–120 ký tự, nội dung 1–2 000 ký tự (specs/013 FR-012). */
const MAX_TITLE = 120;
const MAX_BODY = 2000;

export interface AnnouncementInput {
  title: string;
  body: string;
}

function text(value: unknown, label: string, max: number): string {
  if (typeof value !== 'string' || !value.trim()) throw invalidInput(`${label} không được để trống`);
  const trimmed = value.trim();
  if (trimmed.length > max) throw invalidInput(`${label} tối đa ${max} ký tự`);
  return trimmed;
}

export function parseAnnouncementInput(body: unknown): AnnouncementInput {
  const input = asObject(body);
  return { title: text(input.title, 'Tiêu đề', MAX_TITLE), body: text(input.body, 'Nội dung', MAX_BODY) };
}

export function parseAnnouncementUpdate(body: unknown): Partial<AnnouncementInput> {
  const input = asObject(body);
  const update: Partial<AnnouncementInput> = {
    ...(input.title === undefined ? {} : { title: text(input.title, 'Tiêu đề', MAX_TITLE) }),
    ...(input.body === undefined ? {} : { body: text(input.body, 'Nội dung', MAX_BODY) }),
  };
  if (Object.keys(update).length === 0) throw invalidInput('Không có gì để cập nhật');
  return update;
}

export function toAnnouncementResponse(row: Announcement) {
  return {
    id: row.id,
    title: row.title,
    body: row.body,
    createdAt: row.createdAt.toISOString(),
    editedAt: row.editedAt?.toISOString() ?? null,
  };
}
