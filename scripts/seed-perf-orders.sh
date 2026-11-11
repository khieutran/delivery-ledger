#!/usr/bin/env bash
# Tạo dữ liệu giả để đo độ mượt (specs/010-ui-polish, research R8):
# 20 đơn hôm nay đã liên hệ (5 đơn giờ hẹn quanh lúc chạy để thẻ chớp) và 20 đơn ngày mai chờ liên hệ,
# chia cho một nhân viên. Mật khẩu đọc từ file, không in ra màn hình.
#
# Dùng: ADMIN_PHONE=0900000001 ADMIN_PASSWORD_FILE=… COURIER_PASSWORD_FILE=… scripts/seed-perf-orders.sh <số nhân viên>
set -euo pipefail

COURIER_PHONE="${1:?Thiếu số điện thoại nhân viên}"
: "${ADMIN_PHONE:?Thiếu ADMIN_PHONE}"
: "${ADMIN_PASSWORD_FILE:?Thiếu ADMIN_PASSWORD_FILE}"
: "${COURIER_PASSWORD_FILE:?Thiếu COURIER_PASSWORD_FILE}"
API="${API:-http://localhost:3000}"

ADMIN_PHONE="$ADMIN_PHONE" COURIER_PHONE="$COURIER_PHONE" API="$API" \
ADMIN_PASSWORD_FILE="$ADMIN_PASSWORD_FILE" COURIER_PASSWORD_FILE="$COURIER_PASSWORD_FILE" node --input-type=module <<'JS'
import { readFileSync } from 'node:fs';
import { randomUUID } from 'node:crypto';

const api = process.env.API;
const secret = (file) => readFileSync(file, 'utf8').trim();

async function call(method, path, token, body) {
  const response = await fetch(api + path, {
    method,
    headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await response.text();
  if (!response.ok) throw new Error(`${method} ${path} → ${response.status} ${text.slice(0, 200)}`);
  return text ? JSON.parse(text) : null;
}

const login = (phone, file, app) => call('POST', '/auth/login', null, { phone, password: secret(file), app });
const admin = await login(process.env.ADMIN_PHONE, process.env.ADMIN_PASSWORD_FILE, 'ADMIN_WEB');
const courier = await login(process.env.COURIER_PHONE, process.env.COURIER_PASSWORD_FILE, 'COURIER_APP');

// Giờ Việt Nam hiện tại.
const vnNow = new Date(Date.now() + 7 * 3600_000);
const day = (offset) => new Date(Date.UTC(vnNow.getUTCFullYear(), vnNow.getUTCMonth(), vnNow.getUTCDate() + offset))
  .toISOString().slice(0, 10);
const nowMinutes = vnNow.getUTCHours() * 60 + vnNow.getUTCMinutes();
const clock = (minutes) => {
  const m = Math.max(0, Math.min(23 * 60 + 59, minutes));
  return `${String(Math.floor(m / 60)).padStart(2, '0')}:${String(m % 60).padStart(2, '0')}`;
};

const districts = ['Quận 1', 'Quận 3', 'Quận 4'];
const streets = ['Lê Lợi', 'Nguyễn Trãi', 'Hai Bà Trưng', 'Pasteur', 'Võ Văn Tần'];
function order(index, date, time, tag) {
  return {
    customerName: `Khách Đo ${tag} ${index + 1}`,
    phones: [`0399${String(100000 + index).slice(-6)}`],
    district: districts[index % districts.length],
    address: `${10 + index} ${streets[index % streets.length]}`,
    ceremonyDate: date,
    ceremonyTime: time,
    packageName: 'Gói 1',
    priceVnd: 1_000_000,
    source: 'MANUAL',
  };
}

// 5 đơn quanh lúc chạy: 2 trễ, 3 gần trễ (ngưỡng mặc định 30 phút); 15 đơn rải sau đó.
const near = [-20, -5, 10, 20, 25];
const todayTimes = [...near.map((m) => clock(nowMinutes + m)),
  ...Array.from({ length: 15 }, (_, i) => clock(nowMinutes + 60 + i * 20))];

const created = { today: [], tomorrow: [] };
for (const [i, time] of todayTimes.entries()) {
  created.today.push((await call('POST', '/orders', admin.token, order(i, day(0), time, 'Hôm nay'))).id);
}
for (let i = 0; i < 20; i++) {
  created.tomorrow.push((await call('POST', '/orders', admin.token, order(i, day(1), clock(8 * 60 + i * 30), 'Ngày mai'))).id);
}
await call('POST', '/orders/assign', admin.token, {
  orderIds: [...created.today, ...created.tomorrow],
  assigneeId: courier.user.id,
});
for (const id of created.today) {
  await call('POST', `/me/orders/${id}/contacts`, courier.token, {
    clientId: randomUUID(), result: 'REACHED', phone: '0399000000', recordedAt: new Date().toISOString(),
  });
}
console.log(`Đã tạo ${created.today.length} đơn hôm nay (đã liên hệ) và ${created.tomorrow.length} đơn ngày mai cho ${process.env.COURIER_PHONE}.`);
JS
