'use client';

import type { Activity } from '@/src/types';

const ACTIVITY_TYPE_LABELS: Record<number, string> = {
  1: 'กิจกรรมทั่วไป',
  2: 'การอ่าน',
  3: 'การออกกำลังกาย',
};

const STATUS_LABELS: Record<string, string> = {
  pending: 'รอการอนุมัติ',
  approved: 'อนุมัติแล้ว',
  rejected: 'ปฏิเสธ',
};

const STATUS_COLORS: Record<string, string> = {
  pending: 'text-yellow-600 bg-yellow-50',
  approved: 'text-green-600 bg-green-50',
  rejected: 'text-red-600 bg-red-50',
};

interface InboxDataGridProps {
  activities: Activity[];
  selectedIds: string[];
  onSelectAll: (checked: boolean) => void;
  onSelectOne: (id: string, checked: boolean) => void;
  onReject: (activity: Activity) => void;
}

export default function InboxDataGrid({
  activities,
  selectedIds,
  onSelectAll,
  onSelectOne,
  onReject,
}: InboxDataGridProps) {
  const allSelected =
    activities.length > 0 && selectedIds.length === activities.length;
  const someSelected =
    selectedIds.length > 0 && selectedIds.length < activities.length;

  return (
    <div className="overflow-x-auto rounded-lg border border-gray-200">
      <table className="min-w-full text-sm">
        <thead>
          <tr className="bg-navy text-white">
            <th className="px-4 py-3 text-left w-10">
              <input
                type="checkbox"
                aria-label="เลือกทั้งหมด"
                checked={allSelected}
                ref={(el) => {
                  if (el) el.indeterminate = someSelected;
                }}
                onChange={(e) => onSelectAll(e.target.checked)}
                className="rounded"
              />
            </th>
            <th className="px-4 py-3 text-left">ชื่อนักเรียน</th>
            <th className="px-4 py-3 text-left">ประเภทกิจกรรม</th>
            <th className="px-4 py-3 text-left">วันที่</th>
            <th className="px-4 py-3 text-left">ชั่วโมง</th>
            <th className="px-4 py-3 text-left">หลักฐาน</th>
            <th className="px-4 py-3 text-left">สถานะ</th>
            <th className="px-4 py-3 text-left">Actions</th>
          </tr>
        </thead>
        <tbody className="divide-y divide-gray-100 bg-white">
          {activities.length === 0 && (
            <tr>
              <td colSpan={8} className="px-4 py-8 text-center text-gray-400">
                ไม่มีรายการ
              </td>
            </tr>
          )}
          {activities.map((activity) => (
            <tr key={activity.id} className="hover:bg-gray-50">
              <td className="px-4 py-3">
                <input
                  type="checkbox"
                  aria-label={`เลือก ${activity.studentName}`}
                  checked={selectedIds.includes(activity.id)}
                  onChange={(e) => onSelectOne(activity.id, e.target.checked)}
                  className="rounded"
                />
              </td>
              <td className="px-4 py-3 font-medium text-gray-900">
                {activity.studentName}
              </td>
              <td className="px-4 py-3 text-gray-600">
                {ACTIVITY_TYPE_LABELS[activity.activityTypeId] ??
                  `ประเภท ${activity.activityTypeId}`}
              </td>
              <td className="px-4 py-3 text-gray-600">{activity.activityDate}</td>
              <td className="px-4 py-3 text-gray-600">{activity.hours}</td>
              <td className="px-4 py-3">
                {activity.evidenceUrl ? (
                  <a
                    href={activity.evidenceUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="text-blue-600 underline"
                  >
                    ดูหลักฐาน
                  </a>
                ) : (
                  <span className="text-gray-400">-</span>
                )}
              </td>
              <td className="px-4 py-3">
                <span
                  className={`inline-block px-2 py-0.5 rounded text-xs font-medium ${STATUS_COLORS[activity.status] ?? ''}`}
                >
                  {STATUS_LABELS[activity.status] ?? activity.status}
                </span>
              </td>
              <td className="px-4 py-3">
                {activity.status === 'pending' && (
                  <button
                    onClick={() => onReject(activity)}
                    className="text-red-600 hover:text-red-800 text-xs underline"
                  >
                    ปฏิเสธ
                  </button>
                )}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
