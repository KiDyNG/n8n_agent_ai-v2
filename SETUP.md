# HƯỚNG DẪN CÀI ĐẶT HỆ THỐNG AI MINHKHOA

## 1. CÀI ĐẶT SUPABASE

### Chạy SQL Schema
1. Vào Supabase Dashboard → SQL Editor
2. Copy nội dung file `supabase-schema.sql`
3. Chạy toàn bộ SQL

### Kiểm tra tables đã tạo:
- `message_buffer` - Buffer tin nhắn
- `tasks` - Quản lý công việc
- `notes` - Ghi chú
- `customers` - Khách hàng
- `orders` - Đơn hàng
- `reminders` - Nhắc nhở
- `quote_history` - Lịch sử báo giá
- `learning_memory` - Kiến thức AI học được
- `agent_logs` - Log hệ thống

---

## 2. CÀI ĐẶT CREDENTIALS TRONG N8N

### 2.1 Supabase Postgres
- **Name**: `Supabase Postgres`
- **Host**: `db.xxxx.supabase.co`
- **Database**: `postgres`
- **User**: `postgres`
- **Password**: `[từ Supabase settings]`
- **SSL**: Enabled

### 2.2 Zalo OA Access Token
- **Type**: Header Auth
- **Name**: `Zalo OA Access Token`
- **Header Name**: `access_token`
- **Header Value**: `[access token từ Zalo OA]`

### 2.3 OpenRouter API
- **Name**: `OpenRouter account`
- **API Key**: `[từ openrouter.ai]`

### 2.4 Gemini API Key
- **Type**: Query Auth
- **Name**: `Gemini API Key`
- **Query Param Name**: `key`
- **Query Param Value**: `[API key từ Google AI Studio]`

### 2.5 Pinecone API Key
- **Type**: Header Auth
- **Name**: `Pinecone API Key`
- **Header Name**: `Api-Key`
- **Header Value**: `[từ Pinecone dashboard]`

### 2.6 Tavily API
- **Name**: `Tavily account`
- **API Key**: `[từ tavily.com]`

### 2.7 Google Sheets OAuth2
- **Name**: `Google Sheets account`
- Cấu hình OAuth2 với Google Cloud Console

### 2.8 Google Drive OAuth2
- **Name**: `Google Drive account`
- Cấu hình OAuth2 với Google Cloud Console

### 2.9 ConvertAPI
- **Type**: Bearer Auth
- **Name**: `ConvertAPI`
- **Token**: `[từ convertapi.com]`

---

## 3. IMPORT WORKFLOWS THEO THỨ TỰ

### Bước 1: Import Sub-workflows (không có dependencies)
1. `Xu ly giong noi.json` - Xử lý voice → text
2. `Tra loi giong noi.json` - Text → voice response
3. `Tro ly kien thuc.json` - RAG + Web search
4. `Tro ly cong viec.json` - Tasks, notes, customers, orders
5. `Tro ly ke toan.json` - Báo giá, tính toán
6. `Nhac nho tu dong.json` - Nhắc nhở tự động

### Bước 2: Lấy Workflow IDs
Sau khi import, ghi lại ID của từng workflow:
- `Xu ly giong noi`: `__________________`
- `Tro ly ke toan`: `__________________`
- `Tro ly kien thuc`: `__________________`
- `Tro ly cong viec`: `__________________`

### Bước 3: Update IDs trong Xu ly tin nhan
Mở file `Xu ly tin nhan.json`, tìm và thay thế:
- `XU_LY_GIONG_NOI_WORKFLOW_ID` → ID thực của Xu ly giong noi
- `TRO_LY_KE_TOAN_WORKFLOW_ID` → ID thực của Tro ly ke toan
- `TRO_LY_KIEN_THUC_WORKFLOW_ID` → ID thực của Tro ly kien thuc
- `TRO_LY_CONG_VIEC_WORKFLOW_ID` → ID thực của Tro ly cong viec

### Bước 4: Import Main workflows
7. `Xu ly tin nhan.json` - Xử lý tin nhắn chính
8. `Zalo Gateway.json` - Webhook nhận tin từ Zalo

---

## 4. CẤU HÌNH ZALO WEBHOOK

1. Vào Zalo OA Admin → Cài đặt → Webhook
2. URL: `https://your-n8n-domain.com/webhook/zalo-webhook`
3. Chọn events:
   - `user_send_text`
   - `user_send_image`
   - `user_send_file`
   - `user_send_voice`

---

## 5. CẤU HÌNH BỔ SUNG

### 5.1 Cập nhật BOSS_CHAT_ID
Trong `Nhac nho tu dong.json`, thay `YOUR_BOSS_ZALO_ID` bằng Zalo ID của sếp

### 5.2 Cập nhật Pinecone URL
Trong `Tro ly kien thuc.json`, cập nhật URL Pinecone theo index của bạn:
```
https://[your-index-name].svc.xxx.pinecone.io
```

### 5.3 Google Sheets IDs
Trong `Tro ly ke toan.json`, cập nhật Document IDs của các Google Sheets:
- Sản phẩm: `1gDaQ10mKcENYFZPkxrILvSX0lEDS30V32i6J5agsmOE`
- Vật liệu: `1xajQJ0y-v0pSRW4lQsV6R8W1whVufUqt6B5sbIhmrXQ`
- Tồn kho: `1z4PqH5aF-LKz84jalhWamTRG7OnW_MUkV3YWQlaFOUY`

### 5.4 Google Drive Folder ID
Cập nhật folder ID cho lưu PDF báo giá: `1xHevZYNqdAQGNPwfABKYf1jZ4Bdxi1JY`

---

## 6. DANH SÁCH FILE WORKFLOWS

| File | Mô tả | Trigger |
|------|-------|---------|
| `Zalo Gateway.json` | Nhận webhook từ Zalo | Webhook POST |
| `Xu ly tin nhan.json` | Xử lý tin nhắn chính | Schedule 3s |
| `Xu ly giong noi.json` | Voice → Text | Sub-workflow |
| `Tra loi giong noi.json` | Text → Voice | Sub-workflow |
| `Tro ly ke toan.json` | Báo giá, tính toán | Sub-workflow |
| `Tro ly kien thuc.json` | RAG, Web search | Sub-workflow |
| `Tro ly cong viec.json` | Tasks, Notes, CRM | Sub-workflow |
| `Nhac nho tu dong.json` | Nhắc nhở tự động | Schedule hourly |

---

## 7. KIỂM TRA SAU CÀI ĐẶT

### 7.1 Test Zalo Gateway
```bash
curl -X POST https://your-n8n-domain.com/webhook/zalo-webhook \
  -H "Content-Type: application/json" \
  -d '{
    "event_name": "user_send_text",
    "sender": {"id": "test123", "name": "Test User"},
    "message": {"text": "Xin chào"}
  }'
```

### 7.2 Kiểm tra message_buffer
```sql
SELECT * FROM message_buffer ORDER BY created_at DESC LIMIT 5;
```

### 7.3 Test các chức năng
- [ ] Gửi tin nhắn text → Nhận phản hồi
- [ ] Gửi voice → Được transcribe và trả lời
- [ ] Yêu cầu báo giá → Tạo PDF
- [ ] Thêm task → Lưu vào DB
- [ ] Lưu khách hàng → Lưu vào DB
- [ ] Dạy kiến thức → Lưu vào Pinecone

---

## 8. TROUBLESHOOTING

### Lỗi thường gặp:

1. **Zalo webhook không nhận được tin**
   - Kiểm tra webhook URL có public không
   - Kiểm tra access token còn hạn không

2. **Voice không transcribe được**
   - Kiểm tra Gemini API key
   - Kiểm tra URL audio có accessible không

3. **Báo giá không tạo được PDF**
   - Kiểm tra ConvertAPI credential
   - Kiểm tra quota ConvertAPI

4. **RAG không tìm thấy kết quả**
   - Kiểm tra Pinecone credential
   - Kiểm tra namespace đúng chưa

---

## 9. LIÊN HỆ HỖ TRỢ

Nếu cần hỗ trợ, vui lòng cung cấp:
- Screenshot lỗi
- Log từ n8n execution
- SQL query results
