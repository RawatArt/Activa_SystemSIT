'use client';

import { useState } from 'react';
import type { Student } from '@/src/types';

interface ResetPinModalProps {
  student: Student;
  onReset: () => Promise<{ pin: string }>;
  onClose: () => void;
}

export default function ResetPinModal({ student, onReset, onClose }: ResetPinModalProps) {
  const [pin, setPin] = useState<string | null>(null);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function handleReset() {
    setIsLoading(true);
    setError(null);
    try {
      const result = await onReset();
      setPin(result.pin);
    } catch {
      setError('เกิดข้อผิดพลาด กรุณาลองใหม่');
    } finally {
      setIsLoading(false);
    }
  }

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-labelledby="reset-pin-modal-title"
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/40"
    >
      <div className="bg-white rounded-lg shadow-xl w-full max-w-sm p-6">
        <h2 id="reset-pin-modal-title" className="text-lg font-semibold text-gray-900 mb-1">
          Reset PIN
        </h2>
        <p className="text-sm text-gray-500 mb-4">นักเรียน: {student.name}</p>

        {pin ? (
          <div className="text-center space-y-3">
            <p className="text-sm text-gray-600">PIN ใหม่ของนักเรียน</p>
            <p className="text-4xl font-bold tracking-widest text-navy">{pin}</p>
            <p className="text-xs text-orange font-medium">PIN หมดอายุใน 30 นาที</p>
            <button
              onClick={onClose}
              className="mt-4 w-full px-4 py-2 text-sm rounded border border-gray-300 hover:bg-gray-50"
            >
              ปิด
            </button>
          </div>
        ) : (
          <>
            {error && (
              <p role="alert" className="mb-3 text-sm text-red-600">{error}</p>
            )}
            <p className="text-sm text-gray-600 mb-5">
              ต้องการ Reset PIN สำหรับนักเรียนคนนี้ใช่หรือไม่?
            </p>
            <div className="flex justify-end gap-3">
              <button
                type="button"
                onClick={onClose}
                className="px-4 py-2 text-sm rounded border border-gray-300 hover:bg-gray-50"
              >
                ยกเลิก
              </button>
              <button
                type="button"
                onClick={handleReset}
                disabled={isLoading}
                style={{ backgroundColor: '#1b2c55' }}
                className="px-4 py-2 text-sm rounded text-white disabled:opacity-50"
              >
                {isLoading ? 'กำลังดำเนินการ...' : 'ยืนยัน Reset PIN'}
              </button>
            </div>
          </>
        )}
      </div>
    </div>
  );
}
