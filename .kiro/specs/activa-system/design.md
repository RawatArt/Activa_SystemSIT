# Design Document: Activa System (ระบบบันทึกกิจกรรมพัฒนาผู้เรียน)

## Overview

Activa System เป็นระบบบันทึกและติดตามกิจกรรมพัฒนาผู้เรียน ประกอบด้วย 2 ส่วนหลัก:

1. **Mobile App (Flutter)** — สำหรับนักเรียน ใช้บันทึกกิจกรรม รองรับการทำงานแบบ Offline-first
2. **Web App (Next.js)** — สำหรับครู (พ่อครู-แม่ครู) และแอดมิน ใช้อนุมัติกิจกรรม จัดการนักเรียน และตั้งค่าระบบ

ระบบออกแบบตาม Google Material Design 3 โดยใช้สีหลัก Navy Blue `#1b2c55` และสีเน้น Orange `#FF8400`

---

## Architecture

### High-Level Architecture

```mermaid
graph TB
    subgraph Mobile["📱 Mobile App (Flutter)"]
        MA[Flutter App]
        IsarDB[(Isar Local DB)]
        SecureStorage[flutter_secure_storage]
        MA --> IsarDB
        MA --> SecureStorage
    end

    subgraph Web["💻 Web App (Next.js)"]
        NA[Next.js App Router]
        RQ[React Query Cache]
        Cookie[HTTP-Only Cookie]
        NA --> RQ
        NA --> Cookie
    end

    subgraph Backend["🔌 Backend API"]
        API[REST API /api/v1]
        Storage[Supabase Storage]
        DB[(Database)]
        API --> DB
        API --> Storage
    end

    MA -->|REST + JWT| API
    MA -->|Upload WebP| Storage
    NA -->|REST + Session| API
```

### Offline Sync Architecture (Mobile)

```mermaid
sequenceDiagram
    participant App as Flutter App
    participant Isar as Isar DB
    participant Net as Network Monitor
    participant API as Backend API
    participant S3 as Supabase Storage

    App->>App: Generate client_uuid (UUIDv4)
    App->>Isar: Save activity (status=pending)
    App->>App: Show yellow banner

    Net-->>App: Network restored
    App->>App: Show sync banner "กำลังซิงค์ (1/N)..."
    App->>S3: Upload compressed image (WebP)
    S3-->>App: evidence_url
    App->>API: POST /api/v1/activities/sync (with client_uuid)
    API-->>App: 200 OK
    App->>Isar: Update status=synced
```

---

## Components and Interfaces

### Mobile App Components

#### 1. AppInitializer
- เรียก `GET /api/v1/settings/active-academic-year` เมื่อเปิดแอป
- Cache `start_date` ใน Isar สำหรับใช้ Offline
- ล็อค DatePicker ไม่ให้เลือกวันก่อน `start_date`

#### 2. AuthModule
- `LoginScreen`: รับ Student_ID (5 หลัก) + Password
- `ForcePasswordChangeScreen`: บังคับเปลี่ยนรหัสผ่านครั้งแรก + PDPA Checkbox
- Token เก็บใน `flutter_secure_storage` เท่านั้น

#### 3. DashboardScreen
- App Bar สี `#1b2c55` แสดงชื่อ/ห้อง + Offline Indicator (สี `#FF8400`)
- Donut Chart 4 วง แสดงความคืบหน้าแต่ละหมวดกิจกรรม
- FAB สี `#FF8400` ไอคอน (+) สำหรับเพิ่มกิจกรรม

#### 4. ActivityForms
- **GeneralActivityForm**: รองรับรูปภาพ (compress → WebP < 500KB)
- **ReadingActivityForm**: Radio ภาษาไทย/ต่างประเทศ, hint สำหรับหนังสือต่างประเทศ
- **ExerciseActivityForm**: Dropdown ประเภทการออกกำลังกาย (ไม่มีปุ่มอัปโหลดรูป)

#### 5. OfflineSyncEngine
- Monitor network connectivity
- Queue management ใน Isar DB
- Foreground sync พร้อม progress banner
- Idempotent retry ด้วย `client_uuid` เดิม

### Web App Components

#### 1. GlobalLayout
- Sidebar สี `#1b2c55`, Active Menu highlight สี `#FF8400`
- Top Bar สีขาว, ชื่อผู้ใช้ + ปุ่ม Logout

#### 2. TeacherInbox (`/teacher/inbox`)
- Data Grid พร้อม Pagination (`?page=1&limit=50`)
- Header สี `#1b2c55` ตัวอักษรสีขาว
- Bulk Approve ด้วย Checkbox + ปุ่มสี `#FF8400`
- Reject Modal บังคับกรอก `reject_reason`

#### 3. StudentManagement (`/teacher/students`)
- Pagination (`?page=1&limit=50`)
- Reset PIN → แสดง PIN 6 หลักใน Modal (หมดอายุ 30 นาที)
- Bulk Check-in Modal: Radio (มา/ขาด/ลา/ป่วย), Default = "มาเรียน"

#### 4. AdminSetup (`/admin/setup`)
- Drag & Drop zone รับ `.xlsx`/`.csv`
- เส้นประสี `#1b2c55`, Highlight สีฟ้าเมื่อลากมาวาง
- ปิดปุ่มทั้งหมดระหว่าง Processing + แสดง Progress + สรุปผล

### API Interface Contracts

```typescript
// Activity Payload (Mobile → Server)
interface ActivityPayload {
  activity_type_id: number;
  activity_date: string;        // ISO 8601: "YYYY-MM-DD"
  hours: number;                // decimal allowed
  evidence_url?: string;        // Supabase Storage URL
  client_uuid: string;          // UUIDv4, idempotency key
  extra_data: {
    title?: string;
    location?: string;
    is_foreign_language?: boolean;
  };
}

// Homeroom Check-in Payload (Web → Server)
interface CheckInPayload {
  check_in_date: string;        // ISO 8601: "YYYY-MM-DD"
  attendance_data: {
    present: string[];          // student UUIDs
    absent: string[];
    leave: string[];
    sick: string[];
  };
}

// Academic Year Settings
interface AcademicYearSettings {
  id: number;
  start_date: string;           // ISO 8601
  end_date: string;
  is_active: boolean;
}

// Bulk Approve Payload
interface BulkApprovePayload {
  activity_ids: string[];
}

// Reject Payload
interface RejectPayload {
  activity_id: string;
  reject_reason: string;        // required, non-empty
}
```

---

## Data Models

### Mobile (Isar DB)

```dart
@collection
class ActivityRecord {
  Id id = Isar.autoIncrement;
  late String clientUuid;         // UUIDv4, immutable after creation
  late int activityTypeId;
  late String activityDate;       // "YYYY-MM-DD"
  late double hours;
  String? localImagePath;         // path in ApplicationDocumentsDirectory
  String? evidenceUrl;            // set after successful upload
  late String extraDataJson;      // JSON string
  late String syncStatus;         // "pending" | "syncing" | "synced" | "failed"
  late DateTime createdAt;
  DateTime? syncedAt;
}

@collection
class AcademicYearCache {
  Id id = Isar.autoIncrement;
  late String startDate;
  late String endDate;
  late DateTime cachedAt;
}
```

### Web App State (React Query)

```typescript
// Cached query keys
const QUERY_KEYS = {
  inbox: (page: number) => ['teacher', 'inbox', page],
  students: (page: number) => ['teacher', 'students', page],
  activityDetail: (id: string) => ['activity', id],
};

// Activity status enum
type ActivityStatus = 'pending' | 'approved' | 'rejected';

interface Activity {
  id: string;
  studentId: string;
  studentName: string;
  activityTypeId: number;
  activityDate: string;
  hours: number;
  evidenceUrl?: string;
  status: ActivityStatus;
  rejectReason?: string;
  clientUuid: string;
  extraData: Record<string, unknown>;
  createdAt: string;
}

interface PaginatedResponse<T> {
  data: T[];
  total: number;
  page: number;
  limit: number;
  totalPages: number;
}
```

### Image Processing Pipeline (Mobile)

```mermaid
flowchart LR
    A[เลือกรูปจาก Gallery/Camera] --> B[flutter_image_compress]
    B --> C{ขนาด < 500KB?}
    C -->|Yes| D[แปลงเป็น WebP]
    C -->|No| B
    D --> E[Copy ไปยัง ApplicationDocumentsDirectory]
    E --> F[บันทึก Path ลง Isar DB]
    F --> G{Online?}
    G -->|Yes| H[Upload ไป Supabase Storage]
    G -->|No| I[Queue สำหรับ Sync ภายหลัง]
    H --> J[ได้ evidence_url]
    J --> K[อัปเดต Isar DB]
```

---

