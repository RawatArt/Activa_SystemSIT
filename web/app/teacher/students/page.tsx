'use client';

import { useState } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import GlobalLayout from '@/src/components/GlobalLayout';
import Pagination from '@/src/components/Pagination';
import ResetPinModal from '@/src/components/teacher/ResetPinModal';
import BulkCheckInModal from '@/src/components/teacher/BulkCheckInModal';
import { QUERY_KEYS } from '@/src/lib/queryKeys';
import { getStudents, resetStudentPin, bulkCheckIn } from '@/src/lib/api';
import type { CheckInPayload, Student } from '@/src/types';

export default function StudentsPage() {
  const [page, setPage] = useState(1);
  const [resetTarget, setResetTarget] = useState<Student | null>(null);
  const [showCheckIn, setShowCheckIn] = useState(false);

  const queryClient = useQueryClient();

  const { data, isLoading, isError } = useQuery({
    queryKey: QUERY_KEYS.students(page),
    queryFn: () => getStudents(page, 50),
  });

  const resetPinMutation = useMutation({
    mutationFn: (studentId: string) => resetStudentPin(studentId),
  });

  const checkInMutation = useMutation({
    mutationFn: (payload: CheckInPayload) => bulkCheckIn(payload),
    onSuccess: (_data: void) => {
      setShowCheckIn(false);
      queryClient.invalidateQueries({ queryKey: QUERY_KEYS.students(page) });
    },
  });

  return (
    <GlobalLayout>
      <div className="space-y-4">
        <div className="flex items-center justify-between">
          <h1 className="text-xl font-semibold text-navy">จัดการนักเรียน</h1>
          <button
            onClick={() => setShowCheckIn(true)}
            style={{ backgroundColor: '#FF8400' }}
            className="px-4 py-2 rounded text-white text-sm font-medium"
          >
            บันทึกการเข้าเรียน
          </button>
        </div>

        {isLoading && (
          <p className="text-center text-gray-500 py-8">กำลังโหลด...</p>
        )}
        {isError && (
          <p className="text-center text-red-500 py-8">เกิดข้อผิดพลาด กรุณาลองใหม่</p>
        )}
        {data && (
          <>
            <div className="overflow-x-auto rounded-lg border border-gray-200">
              <table className="min-w-full text-sm">
                <thead>
                  <tr style={{ backgroundColor: '#1b2c55' }} className="text-white">
                    <th className="px-4 py-3 text-left font-medium">ชื่อ-นามสกุล</th>
                    <th className="px-4 py-3 text-left font-medium">รหัสนักเรียน</th>
                    <th className="px-4 py-3 text-left font-medium">ห้อง</th>
                    <th className="px-4 py-3 text-center font-medium">จัดการ</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-gray-100 bg-white">
                  {data.data.map((student) => (
                    <tr key={student.id} className="hover:bg-gray-50">
                      <td className="px-4 py-3 text-gray-900">{student.name}</td>
                      <td className="px-4 py-3 text-gray-600">{student.studentCode}</td>
                      <td className="px-4 py-3 text-gray-600">{student.classroom}</td>
                      <td className="px-4 py-3 text-center">
                        <button
                          onClick={() => setResetTarget(student)}
                          className="px-3 py-1 text-xs rounded border border-navy text-navy hover:bg-navy hover:text-white transition-colors"
                        >
                          Reset PIN
                        </button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <Pagination
              page={data.page}
              totalPages={data.totalPages}
              onPageChange={setPage}
            />
          </>
        )}
      </div>

      {resetTarget && (
        <ResetPinModal
          student={resetTarget}
          onReset={() => resetPinMutation.mutateAsync(resetTarget.id)}
          onClose={() => {
            setResetTarget(null);
            resetPinMutation.reset();
          }}
        />
      )}

      {showCheckIn && data && (
        <BulkCheckInModal
          students={data.data}
          onSubmit={(payload: CheckInPayload) => checkInMutation.mutateAsync(payload)}
          onClose={() => setShowCheckIn(false)}
          isSubmitting={checkInMutation.isPending}
        />
      )}
    </GlobalLayout>
  );
}
