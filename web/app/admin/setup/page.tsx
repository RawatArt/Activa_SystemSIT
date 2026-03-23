'use client';

import { useState } from 'react';
import FileDropZone from '@/src/components/admin/FileDropZone';
import { uploadStudentData, type ImportResult } from '@/src/lib/api';

type UploadState =
  | { status: 'idle' }
  | { status: 'selected'; file: File }
  | { status: 'uploading'; file: File; progress: number }
  | { status: 'complete'; result: ImportResult }
  | { status: 'error'; message: string };

export default function AdminSetupPage() {
  const [state, setState] = useState<UploadState>({ status: 'idle' });

  const isProcessing = state.status === 'uploading';

  function handleFileSelect(file: File) {
    setState({ status: 'selected', file });
  }

  async function handleUpload() {
    if (state.status !== 'selected') return;
    const { file } = state;

    setState({ status: 'uploading', file, progress: 0 });

    try {
      const result = await uploadStudentData(file, (percent) => {
        setState({ status: 'uploading', file, progress: percent });
      });
      setState({ status: 'complete', result });
    } catch (err: unknown) {
      const message =
        err instanceof Error ? err.message : 'เกิดข้อผิดพลาดในการอัปโหลด';
      setState({ status: 'error', message });
    }
  }

  function handleReset() {
    setState({ status: 'idle' });
  }

  return (
    <div className="mx-auto max-w-2xl px-4 py-10">
      <h1 className="mb-2 text-2xl font-bold text-[#1b2c55]">
        นำเข้าข้อมูลนักเรียน
      </h1>
      <p className="mb-8 text-sm text-gray-500">
        อัปโหลดไฟล์ .xlsx หรือ .csv เพื่อนำเข้าข้อมูลนักเรียนเข้าสู่ระบบ
      </p>

      {/* Drop zone — hidden after complete */}
      {state.status !== 'complete' && (
        <FileDropZone
          onFileSelect={handleFileSelect}
          disabled={isProcessing}
        />
      )}

      {/* Selected file info */}
      {state.status === 'selected' && (
        <div className="mt-4 flex items-center justify-between rounded-lg border border-gray-200 bg-gray-50 px-4 py-3">
          <span className="truncate text-sm text-gray-700">
            {state.file.name}
          </span>
          <button
            onClick={() => setState({ status: 'idle' })}
            className="ml-4 shrink-0 text-sm text-gray-400 hover:text-gray-600"
            aria-label="ยกเลิกการเลือกไฟล์"
          >
            ✕
          </button>
        </div>
      )}

      {/* Upload progress */}
      {state.status === 'uploading' && (
        <div className="mt-6 space-y-3">
          <div className="flex items-center justify-between text-sm text-gray-600">
            <span>กำลังอัปโหลด {state.file.name}…</span>
            <span>{state.progress}%</span>
          </div>
          <div className="h-2 w-full overflow-hidden rounded-full bg-gray-200">
            <div
              className="h-full rounded-full bg-[#FF8400] transition-all duration-300"
              style={{ width: `${state.progress}%` }}
              role="progressbar"
              aria-valuenow={state.progress}
              aria-valuemin={0}
              aria-valuemax={100}
            />
          </div>
          <p className="text-center text-xs text-gray-400">
            กรุณารอสักครู่ อย่าปิดหน้าต่างนี้
          </p>
        </div>
      )}

      {/* Summary card */}
      {state.status === 'complete' && (
        <div className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm">
          <h2 className="mb-4 text-lg font-semibold text-[#1b2c55]">
            สรุปผลการนำเข้าข้อมูล
          </h2>
          <div className="grid grid-cols-2 gap-4">
            <div className="rounded-lg bg-green-50 p-4 text-center">
              <p className="text-3xl font-bold text-green-600">
                {state.result.success}
              </p>
              <p className="mt-1 text-sm text-green-700">นำเข้าสำเร็จ</p>
            </div>
            <div className="rounded-lg bg-red-50 p-4 text-center">
              <p className="text-3xl font-bold text-red-500">
                {state.result.failed}
              </p>
              <p className="mt-1 text-sm text-red-600">นำเข้าล้มเหลว</p>
            </div>
          </div>

          {state.result.errors && state.result.errors.length > 0 && (
            <details className="mt-4">
              <summary className="cursor-pointer text-sm text-gray-500 hover:text-gray-700">
                ดูรายละเอียดข้อผิดพลาด ({state.result.errors.length} รายการ)
              </summary>
              <ul className="mt-2 max-h-40 overflow-y-auto rounded-lg bg-gray-50 p-3 text-xs text-gray-600">
                {state.result.errors.map((err, i) => (
                  <li key={i} className="py-0.5">
                    {err}
                  </li>
                ))}
              </ul>
            </details>
          )}

          <button
            onClick={handleReset}
            disabled={isProcessing}
            className="mt-6 w-full rounded-lg border border-[#1b2c55] px-4 py-2 text-sm font-medium text-[#1b2c55] transition-colors hover:bg-[#1b2c55] hover:text-white disabled:cursor-not-allowed disabled:opacity-50"
          >
            อัปโหลดไฟล์ใหม่
          </button>
        </div>
      )}

      {/* Error state */}
      {state.status === 'error' && (
        <div className="mt-4 rounded-lg border border-red-200 bg-red-50 px-4 py-3">
          <p className="text-sm text-red-600">{state.message}</p>
          <button
            onClick={handleReset}
            className="mt-2 text-sm font-medium text-red-700 underline hover:no-underline"
          >
            ลองใหม่อีกครั้ง
          </button>
        </div>
      )}

      {/* Upload button */}
      {(state.status === 'selected' || state.status === 'uploading') && (
        <button
          onClick={handleUpload}
          disabled={isProcessing || state.status !== 'selected'}
          className="mt-6 w-full rounded-lg bg-[#FF8400] px-4 py-3 text-sm font-semibold text-white transition-colors hover:bg-orange-600 disabled:cursor-not-allowed disabled:opacity-50"
        >
          {isProcessing ? 'กำลังประมวลผล…' : 'อัปโหลด'}
        </button>
      )}
    </div>
  );
}
