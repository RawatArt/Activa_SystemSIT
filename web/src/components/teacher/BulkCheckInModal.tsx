'use client';

import { useState } from 'react';
import type { CheckInPayload, Student } from '@/src/types';

type AttendanceStatus = 'present' | 'absent' | 'leave' | 'sick';

const STATUS_OPTIONS: { value: AttendanceStatus; label: string }[] = [
  { value: 'present', label: 'มาเรียน' },
  { value: 'absent', label: 'ขาด' },
  { value: 'leave', label: 'ลา' },
  { value: 'sick', label: 'ป่วย' },
];

interface BulkCheckInModalProps {
  students: Student[];
  onSubmit: (payload: CheckInPayload) => Promise<void>;
  onClose: () => void;
  isSubmitting: boolean;
}

export default function BulkCheckInModal({
  students,
  onSubmit,
  onClose,
  isSubmitting,
}: BulkCheckInModalProps) {
  const [attendance, setAttendance] = useState<Record<string, AttendanceStatus>>(
    () => Object.fromEntries(students.map((s) => [s.id, 'present'])),
  );

  function handleChange(studentId: string, status: AttendanceStatus) {
    setAttendance((prev) => ({ ...prev, [studentId]: status }));
  }

  async function handleSubmit() {
    const today = new Date().toISOString().split('T')[0];
    const payload: CheckInPayload = {
      check_in_date: today,
      attendance_data: {
        present: students.filter((s) => attendance[s.id] === 'present').map((s) => s.id),
        absent: students.filter((s) => attendance[s.id] === 'absent').map((s) => s.id),
        leave: students.filter((s) => attendance[s.id] === 'leave').map((s) => s.id),
        sick: students.filter((s) => attendance[s.id] === 'sick').map((s) => s.id),
      },
    };
    await onSubmit(payload);
  }

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-labelledby="bulk-checkin-modal-title"
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/40"
    >
      <div className="bg-white rounded-lg shadow-xl w-full max-w-2xl flex flex-col max-h-[90vh]">
        <div className="px-6 py-4 border-b border-gray-200">
          <h2 id="bulk-checkin-modal-title" className="text-lg font-semibold text-gray-900">
            บันทึกการเข้าเรียน
          </h2>
        </div>

        <div className="overflow-y-auto flex-1 px-6 py-2">
          <table className="min-w-full text-sm">
            <thead>
              <tr className="text-left text-gray-500 border-b border-gray-100">
                <th className="py-2 font-medium w-1/2">ชื่อ-นามสกุล</th>
                {STATUS_OPTIONS.map((opt) => (
                  <th key={opt.value} className="py-2 font-medium text-center">
                    {opt.label}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-50">
              {students.map((student) => (
                <tr key={student.id} className="hover:bg-gray-50">
                  <td className="py-2 text-gray-900">{student.name}</td>
                  {STATUS_OPTIONS.map((opt) => (
                    <td key={opt.value} className="py-2 text-center">
                      <input
                        type="radio"
                        name={`attendance-${student.id}`}
                        value={opt.value}
                        checked={attendance[student.id] === opt.value}
                        onChange={() => handleChange(student.id, opt.value)}
                        aria-label={`${student.name} ${opt.label}`}
                        className="accent-navy"
                      />
                    </td>
                  ))}
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        <div className="px-6 py-4 border-t border-gray-200 flex justify-end gap-3">
          <button
            type="button"
            onClick={onClose}
            disabled={isSubmitting}
            className="px-4 py-2 text-sm rounded border border-gray-300 hover:bg-gray-50 disabled:opacity-50"
          >
            ยกเลิก
          </button>
          <button
            type="button"
            onClick={handleSubmit}
            disabled={isSubmitting}
            style={{ backgroundColor: '#FF8400' }}
            className="px-4 py-2 text-sm rounded text-white disabled:opacity-50"
          >
            {isSubmitting ? 'กำลังบันทึก...' : 'บันทึกการเข้าเรียน'}
          </button>
        </div>
      </div>
    </div>
  );
}
