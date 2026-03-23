# Implementation Plan: Activa System (ระบบบันทึกกิจกรรมพัฒนาผู้เรียน)

## Overview

แผนการพัฒนาแบ่งออกเป็น 2 ส่วนหลัก: **Mobile App (Flutter/Dart)** และ **Web App (Next.js/TypeScript)** โดยเริ่มจากโครงสร้างพื้นฐาน → Auth → Core Features → Sync Engine → Web UI ตามลำดับ

## Tasks

- [x] 1. ตั้งค่าโครงสร้างโปรเจกต์ Flutter (Mobile App)
  - สร้าง Flutter project พร้อม folder structure: `lib/core`, `lib/features`, `lib/shared`
  - เพิ่ม dependencies ใน `pubspec.yaml`: `isar`, `isar_flutter_libs`, `flutter_secure_storage`, `dio`, `connectivity_plus`, `flutter_image_compress`, `image_picker`, `uuid`, `fl_chart`, `go_router`
  - สร้าง `AppTheme` class กำหนดสี `#1b2c55` (primary) และ `#FF8400` (secondary/FAB) ตาม Material Design 3
  - สร้าง Isar schema files: `ActivityRecord` และ `AcademicYearCache` ตาม data model ในเอกสาร design
  - รัน Isar code generation (`dart run build_runner build`)
  - _Requirements: Mobile App — App Initialization, Data Models_

- [x] 2. Implement AppInitializer และ Academic Year Cache (Mobile)
  - [x] 2.1 สร้าง `AcademicYearService` ที่เรียก `GET /api/v1/settings/active-academic-year`
    - Parse response เป็น `AcademicYearSettings` model
    - บันทึก `start_date` และ `end_date` ลง `AcademicYearCache` ใน Isar
    - Fallback ใช้ cached value เมื่อ offline
    - _Requirements: App Initialization — fetch active academic year, cache start_date_

  - [x] 2.2 เขียน unit test สำหรับ `AcademicYearService`
    - ทดสอบ cache hit/miss logic
    - ทดสอบ fallback เมื่อ network error
    - _Requirements: App Initialization_

  - [x] 2.3 สร้าง `AppInitializer` widget ที่เรียก service เมื่อ app เปิด และ lock DatePicker ด้วย `start_date`
    - สร้าง `DatePickerHelper` ที่ enforce `firstDate = start_date`
    - _Requirements: App Initialization — lock DatePicker_

- [x] 3. Implement Auth Module (Mobile)
  - [x] 3.1 สร้าง `LoginScreen` รับ Student_ID (5 หลัก, numeric keyboard) + Password
    - Validate Student_ID เป็น 5 หลักก่อน submit
    - POST ไป `/api/v1/auth/login`, เก็บ JWT token ใน `flutter_secure_storage`
    - ตรวจสอบ `is_activated` flag: ถ้า `false` → navigate ไป `ForcePasswordChangeScreen`, ถ้า `true` → `/dashboard`
    - _Requirements: Auth — Login, is_activated check_

  - [x] 3.2 เขียน widget test สำหรับ `LoginScreen`
    - ทดสอบ validation Student_ID ไม่ครบ 5 หลัก
    - ทดสอบ navigation ตาม `is_activated` flag
    - _Requirements: Auth — Login_

  - [x] 3.3 สร้าง `ForcePasswordChangeScreen` พร้อม PDPA Checkbox
    - บังคับ check PDPA ก่อน submit ได้
    - POST ไป `/api/v1/auth/change-password`
    - หลัง success → navigate ไป `/dashboard`
    - _Requirements: Auth — ForcePasswordChangeScreen, PDPA Checkbox_

  - [x] 3.4 สร้าง `AuthInterceptor` ใน Dio สำหรับแนบ JWT header ทุก request และ handle 401
    - _Requirements: Auth — Token management_

- [x] 4. Implement DashboardScreen (Mobile)
  - [x] 4.1 สร้าง `DashboardScreen` พร้อม AppBar สี `#1b2c55` แสดงชื่อนักเรียน/ห้อง
    - เรียก `GET /api/v1/dashboard` เพื่อดึงข้อมูล progress แต่ละหมวด
    - แสดง Offline Indicator (สี `#FF8400`) เมื่อ `connectivity_plus` ตรวจพบว่า offline
    - _Requirements: Dashboard — App Bar, Offline Indicator_

  - [x] 4.2 สร้าง `ActivityDonutChart` widget แสดง Donut Chart 4 วง (fl_chart)
    - แต่ละวงแสดง progress ของแต่ละหมวดกิจกรรม (เปอร์เซ็นต์ที่ทำแล้ว/เป้าหมาย)
    - _Requirements: Dashboard — Donut Chart x4 categories_

  - [x] 4.3 เพิ่ม FAB สี `#FF8400` ไอคอน (+) เปิด bottom sheet เลือกประเภทกิจกรรม
    - _Requirements: Dashboard — FAB (+)_

- [x] 5. Implement Activity Forms (Mobile)
  - [x] 5.1 สร้าง `ImagePickerService` สำหรับ compress รูปภาพเป็น WebP < 500KB
    - ใช้ `flutter_image_compress` compress แบบ iterative จนขนาด < 500KB
    - Copy ไฟล์ไปยัง `ApplicationDocumentsDirectory`
    - Return local file path
    - _Requirements: Activity Forms — image compress → WebP <500KB, copy to ApplicationDocumentsDirectory_

  - [x] 5.2 เขียน unit test สำหรับ `ImagePickerService`
    - **Property 1: ไฟล์ output ต้องมีขนาด < 500KB เสมอ**
    - **Validates: Requirements — image compress < 500KB**
    - _Requirements: Activity Forms — image compress_

  - [x] 5.3 สร้าง `GeneralActivityForm` widget
    - Fields: ชื่อกิจกรรม, วันที่ (DatePicker locked ด้วย start_date), ชั่วโมง, สถานที่, รูปภาพ (ใช้ `ImagePickerService`)
    - บันทึก `localImagePath` ลง Isar, generate `client_uuid` (UUIDv4), set `syncStatus = "pending"`
    - _Requirements: Activity Forms — General, save path to Isar_

  - [x] 5.4 สร้าง `ReadingActivityForm` widget
    - Fields: ชื่อหนังสือ, วันที่, ชั่วโมง, Radio ภาษาไทย/ต่างประเทศ
    - เมื่อเลือก "ต่างประเทศ" ให้แสดง hint text และ set `is_foreign_language = true` ใน `extra_data`
    - _Requirements: Activity Forms — Reading, Radio Thai/Foreign, is_foreign_language flag_

  - [x] 5.5 สร้าง `ExerciseActivityForm` widget
    - Fields: วันที่, ชั่วโมง, Dropdown ประเภทการออกกำลังกาย
    - ไม่มีปุ่มอัปโหลดรูปภาพ
    - _Requirements: Activity Forms — Exercise, no image upload, dropdown type_

- [x] 6. Checkpoint — ตรวจสอบ Mobile Forms และ Auth
  - Ensure all tests pass, ask the user if questions arise.

- [x] 7. Implement Offline Sync Engine (Mobile)
  - [x] 7.1 สร้าง `NetworkMonitor` service ใช้ `connectivity_plus` ตรวจสอบสถานะ network
    - Expose `Stream<bool>` สำหรับ online/offline state
    - _Requirements: Offline Sync Engine — Monitor network connectivity_

  - [x] 7.2 สร้าง `SyncQueue` service จัดการ queue ใน Isar
    - Query `ActivityRecord` ที่ `syncStatus == "pending"` หรือ `"failed"`
    - Return list เรียงตาม `createdAt` ascending
    - _Requirements: Offline Sync Engine — Queue management_

  - [x] 7.3 สร้าง `SyncEngine` service ทำ foreground sync
    - Subscribe `NetworkMonitor` stream: เมื่อ online → เริ่ม sync loop
    - สำหรับแต่ละ record: set `syncStatus = "syncing"` → upload image ไป Supabase Storage (ถ้ามี `localImagePath`) → POST `/api/v1/activities/sync` พร้อม `client_uuid` → set `syncStatus = "synced"` และ `syncedAt`
    - แสดง progress banner "กำลังซิงค์ (N/Total)..." ผ่าน `ValueNotifier`
    - Retry ด้วย `client_uuid` เดิม (idempotent) เมื่อ request ล้มเหลว
    - _Requirements: Offline Sync Engine — Upload First then POST, idempotent retry_

  - [x] 7.4 เขียน unit test สำหรับ `SyncEngine`
    - **Property 2: `client_uuid` ต้องไม่เปลี่ยนแปลงระหว่าง retry**
    - **Validates: Requirements — idempotent retry with same client_uuid**
    - ทดสอบ sync order (pending ก่อน failed)
    - _Requirements: Offline Sync Engine_

  - [x] 7.5 สร้าง `SyncBanner` widget แสดงสถานะ sync ใน DashboardScreen
    - สีเหลืองเมื่อมี pending items, สีเขียวเมื่อ sync สำเร็จ
    - _Requirements: Offline Sync Engine — Foreground sync with progress banner_

- [x] 8. ตั้งค่าโครงสร้างโปรเจกต์ Next.js (Web App)
  - สร้าง Next.js project ด้วย App Router, TypeScript, Tailwind CSS
  - เพิ่ม dependencies: `@tanstack/react-query`, `axios`, `react-hook-form`, `zod`, `@hookform/resolvers`
  - กำหนด Tailwind config เพิ่มสี `navy: '#1b2c55'` และ `orange: '#FF8400'`
  - สร้าง TypeScript interfaces ตาม API contracts ในเอกสาร design: `ActivityPayload`, `CheckInPayload`, `AcademicYearSettings`, `BulkApprovePayload`, `RejectPayload`, `Activity`, `PaginatedResponse<T>`
  - สร้าง `QUERY_KEYS` constants
  - _Requirements: Web App — TypeScript interfaces, React Query setup_

- [x] 9. Implement Global Layout (Web App)
  - [x] 9.1 สร้าง `GlobalLayout` component (`app/layout.tsx` หรือ shared layout)
    - Sidebar สี `#1b2c55` พร้อม navigation links
    - Active menu item highlight สี `#FF8400`
    - Top Bar สีขาว แสดงชื่อผู้ใช้ + ปุ่ม Logout
    - _Requirements: Web App — Global Layout, Sidebar, Top Bar_

  - [x] 9.2 สร้าง `QueryProvider` wrapper สำหรับ React Query
    - _Requirements: Web App — React Query setup_

- [x] 10. Implement Teacher Inbox (`/teacher/inbox`)
  - [x] 10.1 สร้าง API client functions สำหรับ Teacher Inbox
    - `getInboxActivities(page, limit)` → `GET /api/v1/teacher/inbox?page=&limit=50`
    - `bulkApproveActivities(ids)` → `POST /api/v1/activities/bulk-approve`
    - `rejectActivity(id, reason)` → `POST /api/v1/activities/reject`
    - _Requirements: Teacher Inbox — Pagination, Bulk Approve, Reject_

  - [x] 10.2 สร้าง `InboxDataGrid` component
    - Columns: Checkbox, ชื่อนักเรียน, ประเภทกิจกรรม, วันที่, ชั่วโมง, หลักฐาน, สถานะ, Actions
    - Header row สี `#1b2c55` ตัวอักษรสีขาว
    - Checkbox สำหรับ select all / individual select
    - _Requirements: Teacher Inbox — Data Grid with Checkbox_

  - [x] 10.3 สร้าง Pagination component และ wire กับ React Query (`useQuery` ด้วย `QUERY_KEYS.inbox(page)`)
    - _Requirements: Teacher Inbox — Pagination ?page=1&limit=50_

  - [x] 10.4 สร้าง Bulk Approve button สี `#FF8400`
    - Enable เฉพาะเมื่อมี checkbox ที่ถูก select
    - เรียก `bulkApproveActivities` แล้ว invalidate query
    - _Requirements: Teacher Inbox — Bulk Approve (#FF8400)_

  - [x] 10.5 สร้าง `RejectModal` component
    - Textarea สำหรับ `reject_reason` (required, validate non-empty ด้วย zod)
    - ปุ่ม Confirm Reject เรียก `rejectActivity` แล้ว invalidate query
    - _Requirements: Teacher Inbox — Reject Modal with required reject_reason_

  - [x] 10.6 เขียน unit test สำหรับ `RejectModal`
    - ทดสอบ validation: ไม่สามารถ submit เมื่อ `reject_reason` ว่าง
    - _Requirements: Teacher Inbox — required reject_reason_

- [x] 11. Implement Student Management (`/teacher/students`)
  - [x] 11.1 สร้าง API client functions สำหรับ Student Management
    - `getStudents(page, limit)` → `GET /api/v1/teacher/students?page=&limit=50`
    - `resetStudentPin(studentId)` → `POST /api/v1/teacher/students/:id/reset-pin`
    - `bulkCheckIn(payload)` → `POST /api/v1/teacher/check-in`
    - _Requirements: Student Management — Pagination, Reset PIN, Bulk Check-in_

  - [x] 11.2 สร้าง Student list table พร้อม Pagination
    - แสดง: ชื่อ, รหัสนักเรียน, ห้อง, ปุ่ม Reset PIN, ปุ่ม Check-in
    - _Requirements: Student Management — Pagination_

  - [x] 11.3 สร้าง `ResetPinModal` component
    - เรียก `resetStudentPin` แล้วแสดง PIN 6 หลักที่ได้รับจาก API
    - แสดงข้อความ "PIN หมดอายุใน 30 นาที"
    - _Requirements: Student Management — Reset PIN Modal (6-digit, 30min expiry)_

  - [x] 11.4 สร้าง `BulkCheckInModal` component
    - แสดงรายชื่อนักเรียนทั้งหมด (~40 คน) พร้อม Radio (มา/ขาด/ลา/ป่วย) ต่อคน
    - Default value = "มาเรียน" (present) สำหรับทุกคน
    - Submit ส่ง `CheckInPayload` เดียวที่รวมทุกคน ไป `bulkCheckIn`
    - _Requirements: Student Management — Bulk Check-in Modal, Radio มา/ขาด/ลา/ป่วย, default=มาเรียน, submit all 40 students as single JSON_

  - [x] 11.5 เขียน unit test สำหรับ `BulkCheckInModal`
    - **Property 3: ทุก student ต้องมี attendance status ใน payload เสมอ (ไม่มี student ที่หายไป)**
    - **Validates: Requirements — submit all 40 students as single JSON**
    - ทดสอบ default value = "มาเรียน"
    - _Requirements: Student Management — Bulk Check-in_

- [x] 12. Checkpoint — ตรวจสอบ Web Teacher Features
  - Ensure all tests pass, ask the user if questions arise.

- [x] 13. Implement Admin Setup (`/admin/setup`)
  - [x] 13.1 สร้าง API client function สำหรับ upload file
    - `uploadStudentData(file)` → `POST /api/v1/admin/import` (multipart/form-data)
    - _Requirements: Admin Setup — Drag & Drop .xlsx/.csv_

  - [x] 13.2 สร้าง `FileDropZone` component
    - รับ `.xlsx` และ `.csv` เท่านั้น (validate file type)
    - เส้นประสี `#1b2c55` ปกติ, เปลี่ยนเป็น highlight สีฟ้าเมื่อ `dragover`
    - Handle `onDrop`, `onDragOver`, `onDragLeave` events
    - _Requirements: Admin Setup — Drag & Drop, highlight on drag_

  - [x] 13.3 สร้าง upload flow พร้อม progress และ disable state
    - ระหว่าง processing: disable ปุ่มทั้งหมดใน page, แสดง progress indicator
    - หลัง complete: แสดง summary (จำนวน record ที่ import สำเร็จ/ล้มเหลว)
    - _Requirements: Admin Setup — disable all during processing, show progress + summary_

  - [x] 13.4 เขียน unit test สำหรับ `FileDropZone`
    - ทดสอบ reject ไฟล์ที่ไม่ใช่ `.xlsx`/`.csv`
    - ทดสอบ drag state transitions
    - _Requirements: Admin Setup — Drag & Drop .xlsx/.csv_

- [x] 14. Implement Auth (Web App)
  - สร้าง login page (`/login`) สำหรับ Teacher/Admin
  - Handle HTTP-Only Cookie session จาก API response
  - สร้าง middleware (`middleware.ts`) redirect unauthenticated users ไป `/login`
  - _Requirements: Web App — Auth, HTTP-Only Cookie_

- [x] 15. Final Checkpoint — ตรวจสอบระบบทั้งหมด
  - Ensure all tests pass, ask the user if questions arise.

## Notes

- Tasks ที่มี `*` เป็น optional สามารถข้ามได้เพื่อความเร็วใน MVP
- แต่ละ task อ้างอิง requirements เพื่อ traceability
- Mobile App ใช้ **Flutter/Dart**, Web App ใช้ **TypeScript/Next.js**
- Checkpoints ช่วย validate ความถูกต้องแบบ incremental
- Property tests ตรวจสอบ invariants ที่สำคัญ: image size, client_uuid immutability, attendance completeness
