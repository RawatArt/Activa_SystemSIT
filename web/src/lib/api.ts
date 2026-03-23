import axios from 'axios';
import type {
  Activity,
  BulkApprovePayload,
  CheckInPayload,
  LoginPayload,
  LoginResponse,
  PaginatedResponse,
  RejectPayload,
  ResetPinResponse,
  Student,
} from '@/src/types';

const apiClient = axios.create({
  baseURL: process.env.NEXT_PUBLIC_API_URL ?? '/api/v1',
  withCredentials: true,
});

// Teacher Inbox
export async function getInboxActivities(
  page: number,
  limit = 50,
): Promise<PaginatedResponse<Activity>> {
  const { data } = await apiClient.get<PaginatedResponse<Activity>>(
    '/teacher/inbox',
    { params: { page, limit } },
  );
  return data;
}

export async function bulkApproveActivities(ids: string[]): Promise<void> {
  const payload: BulkApprovePayload = { activity_ids: ids };
  await apiClient.post('/activities/bulk-approve', payload);
}

export async function rejectActivity(id: string, reason: string): Promise<void> {
  const payload: RejectPayload = { activity_id: id, reject_reason: reason };
  await apiClient.post('/activities/reject', payload);
}

// Student Management
export async function getStudents(
  page: number,
  limit = 50,
): Promise<PaginatedResponse<Student>> {
  const { data } = await apiClient.get<PaginatedResponse<Student>>(
    '/teacher/students',
    { params: { page, limit } },
  );
  return data;
}

export async function resetStudentPin(studentId: string): Promise<ResetPinResponse> {
  const { data } = await apiClient.post<ResetPinResponse>(
    `/teacher/students/${studentId}/reset-pin`,
  );
  return data;
}

export async function bulkCheckIn(payload: CheckInPayload): Promise<void> {
  await apiClient.post('/teacher/check-in', payload);
}

// Auth
export async function login(payload: LoginPayload): Promise<LoginResponse> {
  const { data } = await apiClient.post<LoginResponse>('/auth/login', payload);
  return data;
}

export async function logout(): Promise<void> {
  await apiClient.post('/auth/logout');
}

// Admin Setup
export interface ImportResult {
  success: number;
  failed: number;
  errors?: string[];
}

export async function uploadStudentData(
  file: File,
  onUploadProgress?: (percent: number) => void,
): Promise<ImportResult> {
  const formData = new FormData();
  formData.append('file', file);
  const { data } = await apiClient.post<ImportResult>('/admin/import', formData, {
    headers: { 'Content-Type': 'multipart/form-data' },
    onUploadProgress: (e) => {
      if (onUploadProgress && e.total) {
        onUploadProgress(Math.round((e.loaded * 100) / e.total));
      }
    },
  });
  return data;
}
