'use client';

import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';

const rejectSchema = z.object({
  reject_reason: z.string().trim().min(1, 'กรุณากรอกเหตุผลการปฏิเสธ'),
});

type RejectFormValues = z.infer<typeof rejectSchema>;

interface RejectModalProps {
  activityId: string;
  studentName: string;
  onConfirm: (activityId: string, reason: string) => Promise<void>;
  onClose: () => void;
}

export default function RejectModal({
  activityId,
  studentName,
  onConfirm,
  onClose,
}: RejectModalProps) {
  const {
    register,
    handleSubmit,
    formState: { errors, isSubmitting },
  } = useForm<RejectFormValues>({
    resolver: zodResolver(rejectSchema),
  });

  async function onSubmit(values: RejectFormValues) {
    await onConfirm(activityId, values.reject_reason);
    onClose();
  }

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-labelledby="reject-modal-title"
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/40"
    >
      <div className="bg-white rounded-lg shadow-xl w-full max-w-md p-6">
        <h2 id="reject-modal-title" className="text-lg font-semibold text-gray-900 mb-1">
          ปฏิเสธกิจกรรม
        </h2>
        <p className="text-sm text-gray-500 mb-4">นักเรียน: {studentName}</p>

        <form onSubmit={handleSubmit(onSubmit)} noValidate>
          <label
            htmlFor="reject_reason"
            className="block text-sm font-medium text-gray-700 mb-1"
          >
            เหตุผลการปฏิเสธ <span className="text-red-500">*</span>
          </label>
          <textarea
            id="reject_reason"
            rows={4}
            {...register('reject_reason')}
            className="w-full rounded border border-gray-300 px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-navy"
            placeholder="กรุณาระบุเหตุผล..."
          />
          {errors.reject_reason && (
            <p role="alert" className="mt-1 text-xs text-red-600">
              {errors.reject_reason.message}
            </p>
          )}

          <div className="flex justify-end gap-3 mt-5">
            <button
              type="button"
              onClick={onClose}
              className="px-4 py-2 text-sm rounded border border-gray-300 hover:bg-gray-50"
            >
              ยกเลิก
            </button>
            <button
              type="submit"
              disabled={isSubmitting}
              className="px-4 py-2 text-sm rounded bg-red-600 text-white hover:bg-red-700 disabled:opacity-50"
            >
              {isSubmitting ? 'กำลังบันทึก...' : 'ยืนยันการปฏิเสธ'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
