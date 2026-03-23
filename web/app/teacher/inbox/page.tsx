'use client';

import { useState } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import GlobalLayout from '@/src/components/GlobalLayout';
import InboxDataGrid from '@/src/components/teacher/InboxDataGrid';
import RejectModal from '@/src/components/teacher/RejectModal';
import Pagination from '@/src/components/Pagination';
import { QUERY_KEYS } from '@/src/lib/queryKeys';
import {
  getInboxActivities,
  bulkApproveActivities,
  rejectActivity,
} from '@/src/lib/api';
import type { Activity } from '@/src/types';

export default function TeacherInboxPage() {
  const [page, setPage] = useState(1);
  const [selectedIds, setSelectedIds] = useState<string[]>([]);
  const [rejectTarget, setRejectTarget] = useState<Activity | null>(null);

  const queryClient = useQueryClient();

  const { data, isLoading, isError } = useQuery({
    queryKey: QUERY_KEYS.inbox(page),
    queryFn: () => getInboxActivities(page, 50),
  });

  const approveMutation = useMutation({
    mutationFn: bulkApproveActivities,
    onSuccess: () => {
      setSelectedIds([]);
      queryClient.invalidateQueries({ queryKey: QUERY_KEYS.inbox(page) });
    },
  });

  const rejectMutation = useMutation({
    mutationFn: ({ id, reason }: { id: string; reason: string }) =>
      rejectActivity(id, reason),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: QUERY_KEYS.inbox(page) });
    },
  });

  function handleSelectAll(checked: boolean) {
    setSelectedIds(checked ? (data?.data.map((a) => a.id) ?? []) : []);
  }

  function handleSelectOne(id: string, checked: boolean) {
    setSelectedIds((prev) =>
      checked ? [...prev, id] : prev.filter((x) => x !== id),
    );
  }

  async function handleRejectConfirm(activityId: string, reason: string) {
    await rejectMutation.mutateAsync({ id: activityId, reason });
  }

  return (
    <GlobalLayout>
      <div className="space-y-4">
        <div className="flex items-center justify-between">
          <h1 className="text-xl font-semibold text-navy">กล่องรับกิจกรรม</h1>
          <button
            onClick={() => approveMutation.mutate(selectedIds)}
            disabled={selectedIds.length === 0 || approveMutation.isPending}
            style={{ backgroundColor: selectedIds.length > 0 ? '#FF8400' : undefined }}
            className="px-4 py-2 rounded text-white text-sm font-medium disabled:bg-gray-300 disabled:cursor-not-allowed transition-colors"
          >
            {approveMutation.isPending
              ? 'กำลังอนุมัติ...'
              : `อนุมัติที่เลือก (${selectedIds.length})`}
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
            <InboxDataGrid
              activities={data.data}
              selectedIds={selectedIds}
              onSelectAll={handleSelectAll}
              onSelectOne={handleSelectOne}
              onReject={setRejectTarget}
            />
            <Pagination
              page={data.page}
              totalPages={data.totalPages}
              onPageChange={setPage}
            />
          </>
        )}
      </div>

      {rejectTarget && (
        <RejectModal
          activityId={rejectTarget.id}
          studentName={rejectTarget.studentName}
          onConfirm={handleRejectConfirm}
          onClose={() => setRejectTarget(null)}
        />
      )}
    </GlobalLayout>
  );
}
