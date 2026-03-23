// Activity Payload (Mobile → Server)
export interface ActivityPayload {
  activity_type_id: number;
  activity_date: string; // ISO 8601: "YYYY-MM-DD"
  hours: number; // decimal allowed
  evidence_url?: string; // Supabase Storage URL
  client_uuid: string; // UUIDv4, idempotency key
  extra_data: {
    title?: string;
    location?: string;
    is_foreign_language?: boolean;
  };
}

// Homeroom Check-in Payload (Web → Server)
export interface CheckInPayload {
  check_in_date: string; // ISO 8601: "YYYY-MM-DD"
  attendance_data: {
    present: string[]; // student UUIDs
    absent: string[];
    leave: string[];
    sick: string[];
  };
}

// Academic Year Settings
export interface AcademicYearSettings {
  id: number;
  start_date: string; // ISO 8601
  end_date: string;
  is_active: boolean;
}

// Bulk Approve Payload
export interface BulkApprovePayload {
  activity_ids: string[];
}

// Reject Payload
export interface RejectPayload {
  activity_id: string;
  reject_reason: string; // required, non-empty
}

// Activity status
export type ActivityStatus = 'pending' | 'approved' | 'rejected';

export interface Activity {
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

export interface PaginatedResponse<T> {
  data: T[];
  total: number;
  page: number;
  limit: number;
  totalPages: number;
}

export interface Student {
  id: string;
  studentCode: string;
  name: string;
  classroom: string;
}

export interface ResetPinResponse {
  pin: string; // 6-digit PIN
}

// Auth
export interface LoginPayload {
  username: string;
  password: string;
}

export interface LoginResponse {
  user: {
    id: string;
    name: string;
    role: 'teacher' | 'admin';
  };
}
