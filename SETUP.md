# 🚀 MinhKhoa AI Agent - Hướng Dẫn Cài Đặt

## 📋 Tổng Quan Kiến Trúc

```
ZALO → zalo-gateway → message_buffer (Postgres)
                              ↓
                    message-processor (Main Agent/Dispatcher)
                              ↓
         ┌────────────────────┼────────────────────┐
         ↓                    ↓                    ↓
  quotation-agent      knowledge-agent      workspace-agent
  (Báo giá)            (RAG + Search)       (Tasks, Notes, CRM)
```

## 📁 Danh Sách Files

| File | Mô tả |
|------|-------|
| `supabase-schema.sql` | Schema database cho Supabase |
| `zalo-gateway.json` | Webhook nhận tin từ Zalo |
| `message-processor.json` | Main Agent - Dispatcher điều phối |
| `quotation-agent.json` | Agent tạo báo giá (từ Tro_ly_ke_toan) |
| `knowledge-agent.json` | Agent RAG + Web Search |
| `workspace-agent.json` | Agent quản lý Tasks, Notes, CRM |
| `voice-processor.json` | Xử lý voice → text |
| `reminder-scheduler.json` | Cron gửi nhắc nhở |

---

## 🔧 Bước 1: Chuẩn Bị Database

### 1.1 Chạy SQL Schema

1. Vào **Supabase Dashboard** → **SQL Editor**
2. Copy toàn bộ nội dung file `supabase-schema.sql`
3. Paste và chạy
4. Kiểm tra các tables đã được tạo:
   - `message_buffer`
   - `tasks`
   - `notes`
   - `customers`
   - `orders`
   - `reminders`
   - `quote_history`
   - `learning_memory`
   - `agent_logs`
   - `chat_sessions`

### 1.2 Tạo Postgres Credential trong n8n

1. Vào **n8n** → **Credentials** → **Add Credential**
2. Chọn **Postgres**
3. Điền thông tin:
   - **Host**: `aws-0-ap-southeast-1.pooler.supabase.com`
   - **Port**: `6543`
   - **Database**: `postgres`
   - **User**: `postgres.hslahgmsczptwopomatn`
   - **Password**: (password của bạn)
   - **SSL**: `require`
4. Lưu và ghi nhớ **Credential ID**

---

## 📥 Bước 2: Import Workflows

### 2.1 Thứ tự Import

1. `voice-processor.json`
2. `knowledge-agent.json`
3. `workspace-agent.json`
4. `quotation-agent.json`
5. `reminder-scheduler.json`
6. `message-processor.json`
7. `zalo-gateway.json`

### 2.2 Cách Import

1. Vào **n8n** → **Workflows** → **Import from File**
2. Chọn file JSON
3. Save workflow
4. Ghi lại **Workflow ID** (trong URL: `/workflow/XXXXX`)

---

## ⚙️ Bước 3: Cập Nhật Credentials

### 3.1 Thay thế Credential IDs

Trong mỗi workflow, tìm và thay thế:

| Placeholder | Thay bằng |
|-------------|-----------|
| `YOUR_POSTGRES_CREDENTIAL_ID` | ID của Postgres credential |
| `YOUR_GEMINI_CREDENTIAL_ID` | ID của Gemini API credential |
| `YOUR_PINECONE_CREDENTIAL_ID` | ID của Pinecone credential |
| `YOUR_ZALO_CREDENTIAL_ID` | ID của Zalo OA credential |

### 3.2 Tạo Credentials Cần Thiết

#### Gemini API (httpQueryAuth)
- **Name**: `Gemini API Key`
- **Query Parameter Name**: `key`
- **Value**: API key của bạn

#### Pinecone API (httpHeaderAuth)
- **Name**: `Pinecone API Key`
- **Header Name**: `Api-Key`
- **Value**: API key của bạn

#### Zalo OA (httpHeaderAuth)
- **Name**: `Zalo OA Access Token`
- **Header Name**: `access_token`
- **Value**: Access token của OA

---

## 🔗 Bước 4: Cập Nhật Workflow IDs

### 4.1 Trong `message-processor.json`

Tìm và thay thế các Workflow IDs:

```json
"VOICE_PROCESSOR_WORKFLOW_ID" → ID thực của voice-processor
"QUOTATION_AGENT_WORKFLOW_ID" → ID thực của quotation-agent
"KNOWLEDGE_AGENT_WORKFLOW_ID" → ID thực của knowledge-agent
"WORKSPACE_AGENT_WORKFLOW_ID" → ID thực của workspace-agent
```

### 4.2 Trong `reminder-scheduler.json`

Thay thế `YOUR_BOSS_ZALO_ID` bằng Zalo ID thực của sếp.

---

## 🌐 Bước 5: Đăng Ký Zalo Webhook

### 5.1 Lấy Webhook URL

1. Mở workflow `zalo-gateway`
2. Click vào node **Zalo Webhook**
3. Copy **Production URL** hoặc **Test URL**

### 5.2 Đăng ký trên Zalo OA Dashboard

1. Vào **Zalo OA Admin** → **Quản lý OA** → **Webhook**
2. Dán webhook URL
3. Chọn các events:
   - `user_send_text`
   - `user_send_image`
   - `user_send_file`
   - `user_send_voice`
4. Lưu và xác nhận

---

## ✅ Bước 6: Activate Workflows

Activate theo thứ tự:

1. ✅ `voice-processor`
2. ✅ `knowledge-agent`
3. ✅ `workspace-agent`
4. ✅ `quotation-agent`
5. ✅ `reminder-scheduler`
6. ✅ `message-processor`
7. ✅ `zalo-gateway`

---

## 🧪 Bước 7: Test

### Test Cases

| Test | Input | Expected |
|------|-------|----------|
| Text đơn giản | "Hello" | "Dạ chào sếp..." |
| Báo giá | "Báo giá 2 tủ quần áo cho khách A" | PDF báo giá |
| Lưu kiến thức | "Nhớ là giá gỗ sồi 16 triệu" | Xác nhận đã lưu |
| Tìm kiến thức | "Giá gỗ sồi của mình bao nhiêu" | Trả về 16 triệu |
| Tạo task | "Thêm việc giao hàng cho khách B" | Xác nhận đã tạo task |
| Báo cáo | "Báo cáo tuần này" | Thống kê tuần |

---

## 🔍 Troubleshooting

### Lỗi thường gặp

1. **"Credential not found"**
   - Kiểm tra credential ID đã được thay thế chưa
   - Đảm bảo credential đã được lưu

2. **"Workflow not found"**
   - Kiểm tra workflow ID đã được thay thế chưa
   - Đảm bảo workflow đã được save

3. **"Connection refused"**
   - Kiểm tra Supabase connection string
   - Đảm bảo SSL được bật

4. **"Zalo webhook không nhận tin"**
   - Kiểm tra webhook URL đúng chưa
   - Đảm bảo workflow đã được activate
   - Kiểm tra access token còn hạn không

---

## 📊 Thông tin Credentials

### Supabase Postgres
```
Host: aws-0-ap-southeast-1.pooler.supabase.com
Port: 6543
Database: postgres
User: postgres.hslahgmsczptwopomatn
```

### Zalo OA
```
OA ID: 579745863508352884
```

### Pinecone
```
Host: minhkhoa-knowledge-db0pu9l.svc.aped-4627-b74a.pinecone.io
Namespace: minhkhoa
```

### Google Sheets
```
Sản phẩm: 1gDaQ10mKcENYFZPkxrILvSX0lEDS30V32i6J5agsmOE
Vật liệu: 1xajQJ0y-v0pSRW4lQsV6R8W1whVufUqt6B5sbIhmrXQ
Tồn kho: 1z4PqH5aF-LKz84jalhWamTRG7OnW_MUkV3YWQlaFOUY
Log: 1ZH2m2ilxfmOsL2nHvX7eN7LVcbIAbjWerXziqFem094
```

---

## 📞 Hỗ Trợ

Nếu gặp vấn đề, kiểm tra:
1. n8n Execution History để xem lỗi
2. Supabase Logs
3. Pinecone Dashboard

---

**Good luck! 🍀**

