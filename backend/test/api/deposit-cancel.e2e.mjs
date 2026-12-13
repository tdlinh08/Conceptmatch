// 6C (13/12/2026): SĐT liên hệ bắt buộc, cọc mô phỏng chuyển khoản, khách tự huỷ trước 24 giờ
import { execSync } from 'node:child_process';
const API = process.env.API_URL ?? 'http://localhost:3000/api/v1';
const sql = (q) => execSync(`psql "${process.env.TEST_DATABASE_URL}" -qtAc "${q}"`).toString().trim();
let pass = 0, fail = 0;
const ok = (c, n, x = '') => { if (c) { pass++; console.log('  ✔', n); } else { fail++; console.log('  ✘', n, x); } };
const call = async (m, p, t, b) => { const r = await fetch(API + p, { method: m, headers: { ...(t && { Authorization: `Bearer ${t}` }), ...(b && { 'Content-Type': 'application/json' }) }, body: b ? JSON.stringify(b) : undefined }); let d = null; try { d = await r.json(); } catch {} return { status: r.status, data: d }; };
const login = async (e, p) => (await call('POST', '/auth/login', null, { email: e, password: p })).data.access_token;
await call('POST', '/auth/register', null, { full_name: 'Chủ C', email: 'own6c@t.test', password: '12345678', role: 'studio_owner' });
await call('POST', '/auth/register', null, { full_name: 'Khách C', email: 'kh6c@t.test', password: '12345678' });
const owner = await login('own6c@t.test', '12345678'), khach = await login('kh6c@t.test', '12345678'), admin = await login('admin@t.test', 'Admin@123');
const sid = (await call('POST', '/studios', owner, { name: 'Studio Cọc', address: '1', district: 'Ba Đình', phone: '0900000666', bank_code: 'vcb', bank_account_no: '0123456789', bank_account_name: 'nguyen van a' })).data.id;
const setId = (await call('POST', `/studios/${sid}/sets`, owner, { name: 'Set 1', capacity: 4, avatar_url: '/uploads/sets/a.jpg' })).data.id;
const pkg = (await call('POST', `/studios/${sid}/sets/${setId}/packages`, owner, { name: 'G1', duration_minutes: 60, price: 300000, included_people: 2, max_people: 4 })).data.id;
await call('PATCH', `/admin/studios/${sid}/approve`, admin);
// Ngày chụp: 10 ngày sau hôm nay (không viết cứng ngày để bộ test không "hết hạn")
const D = new Date(Date.now() + 10 * 86400_000).toISOString().slice(0, 10);
const body = (h, extra = {}) => ({ package_id: pkg, start_time: `${D}T${h}:00:00`, num_people: 2, ...extra });

console.log('1. Số điện thoại liên hệ');
let r = await call('POST', '/bookings', khach, body('09'));
ok(r.status === 400, 'thiếu contact_phone -> 400', JSON.stringify(r.data));
r = await call('POST', '/bookings', khach, body('09', { contact_phone: '12345' }));
ok(r.status === 400 && /không hợp lệ/.test(JSON.stringify(r.data.message)), 'SĐT sai -> 400');
r = await call('POST', '/bookings', khach, body('09', { contact_phone: '090 123.4567' }));
ok(r.status === 201 && r.data.contact_phone === '0901234567', 'SĐT có dấu cách/chấm -> được chuẩn hoá', JSON.stringify(r.data?.contact_phone));
const b1 = r.data.id;
const me = (await call('GET', '/auth/me', khach)).data;
ok(me.phone === '0901234567', 'đặt lịch xong -> SĐT lưu vào hồ sơ (auth/me)', JSON.stringify(me));
r = await call('PATCH', '/users/me/phone', khach, { phone: '+84912345678' });
ok(r.status === 200 && r.data.phone === '+84912345678', 'PATCH /users/me/phone', JSON.stringify(r.data));

console.log('2. Cọc mô phỏng chuyển khoản');
r = await call('GET', `/bookings/${b1}`, khach);
ok(r.data.deposit_status === 'unpaid' && /^HP[0-9A-F]{8}$/.test(r.data.transfer_note), 'chi tiết đơn: chưa cọc + có mã chuyển khoản', JSON.stringify([r.data.deposit_status, r.data.transfer_note]));
ok(r.data.studio.bank_code === 'VCB' && r.data.studio.bank_account_name === 'NGUYEN VAN A', 'tài khoản nhận cọc của studio (tự in hoa)', JSON.stringify(r.data.studio));
r = await call('PATCH', `/bookings/${b1}/deposit-claim`, owner);
ok(r.status === 403, 'chủ studio không bấm "tôi đã chuyển" thay khách');
r = await call('PATCH', `/bookings/${b1}/deposit-claim`, khach);
ok(r.status === 200 && r.data.deposit_status === 'claimed', 'khách báo đã chuyển -> claimed', JSON.stringify(r.data));
const nOwner = (await call('GET', '/notifications', owner)).data;
ok(JSON.stringify(nOwner).includes('deposit_claimed'), 'chủ studio nhận thông báo deposit_claimed');
r = await call('PATCH', `/bookings/${b1}/deposit-received`, khach);
ok(r.status === 403, 'khách không tự xác nhận "đã nhận cọc"');
r = await call('PATCH', `/bookings/${b1}/deposit-received`, owner);
ok(r.status === 200 && r.data.deposit_status === 'received', 'chủ studio xác nhận đã nhận cọc', JSON.stringify(r.data));
r = await call('GET', `/bookings/studio?studio_id=${sid}`, owner);
ok(r.data.data[0].deposit_status === 'received' && r.data.data[0].contact_phone === '0901234567', 'danh sách đơn của chủ có SĐT khách + trạng thái cọc');

console.log('3. Khách tự huỷ');
const b2 = (await call('POST', '/bookings', khach, body('11', { contact_phone: '0901234567' }))).data.id;
await call('PATCH', `/bookings/${b2}/status`, owner, { status: 'confirmed' });
r = await call('GET', '/bookings', khach);
ok(r.data.data.find((x) => x.id === b2)?.can_cancel === true, 'đã xác nhận, còn 10 ngày -> can_cancel = true');
r = await call('DELETE', `/bookings/${b2}`, khach);
ok(r.status === 200, 'huỷ đơn đã xác nhận khi còn > 24 giờ -> được', JSON.stringify(r.data));
const b3 = (await call('POST', '/bookings', khach, body('13', { contact_phone: '0901234567' }))).data.id;
await call('PATCH', `/bookings/${b3}/status`, owner, { status: 'confirmed' });
sql(`UPDATE bookings SET start_time = now() + interval '5 hour', end_time = now() + interval '6 hour' WHERE id = '${b3}'`);
r = await call('GET', `/bookings/${b3}`, khach);
ok(r.data.can_cancel === false && r.data.cancel_min_hours === 24, 'còn 5 giờ -> can_cancel = false', JSON.stringify([r.data.can_cancel, r.data.cancel_min_hours]));
r = await call('DELETE', `/bookings/${b3}`, khach);
ok(r.status === 409 && /24 giờ/.test(r.data.message), 'huỷ sát giờ -> 409 kèm hướng dẫn nhắn studio', JSON.stringify(r.data));

console.log(`\nKẾT QUẢ: ${pass} đạt, ${fail} lỗi`);
process.exit(fail ? 1 : 0);
