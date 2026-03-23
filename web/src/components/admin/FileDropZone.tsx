'use client';

import React, { useRef, useState } from 'react';

const ACCEPTED_TYPES = [
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', // .xlsx
  'application/vnd.ms-excel', // .xls (fallback)
  'text/csv',
];
const ACCEPTED_EXTENSIONS = ['.xlsx', '.csv'];

function isValidFile(file: File): boolean {
  const ext = file.name.toLowerCase().slice(file.name.lastIndexOf('.'));
  return (
    ACCEPTED_EXTENSIONS.includes(ext) || ACCEPTED_TYPES.includes(file.type)
  );
}

export interface FileDropZoneProps {
  onFileSelect: (file: File) => void;
  disabled?: boolean;
}

export default function FileDropZone({ onFileSelect, disabled = false }: FileDropZoneProps) {
  const [isDragOver, setIsDragOver] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const inputRef = useRef<HTMLInputElement>(null);

  function handleFile(file: File) {
    if (!isValidFile(file)) {
      setError('รองรับเฉพาะไฟล์ .xlsx และ .csv เท่านั้น');
      return;
    }
    setError(null);
    onFileSelect(file);
  }

  function onDragOver(e: React.DragEvent<HTMLDivElement>) {
    e.preventDefault();
    if (!disabled) setIsDragOver(true);
  }

  function onDragLeave(e: React.DragEvent<HTMLDivElement>) {
    e.preventDefault();
    setIsDragOver(false);
  }

  function onDrop(e: React.DragEvent<HTMLDivElement>) {
    e.preventDefault();
    setIsDragOver(false);
    if (disabled) return;
    const file = e.dataTransfer.files[0];
    if (file) handleFile(file);
  }

  function onInputChange(e: React.ChangeEvent<HTMLInputElement>) {
    const file = e.target.files?.[0];
    if (file) handleFile(file);
    // reset so same file can be re-selected
    e.target.value = '';
  }

  return (
    <div>
      <div
        role="button"
        aria-label="drop zone สำหรับอัปโหลดไฟล์"
        tabIndex={disabled ? -1 : 0}
        onDragOver={onDragOver}
        onDragLeave={onDragLeave}
        onDrop={onDrop}
        onClick={() => !disabled && inputRef.current?.click()}
        onKeyDown={(e) => {
          if (!disabled && (e.key === 'Enter' || e.key === ' ')) {
            inputRef.current?.click();
          }
        }}
        data-testid="file-drop-zone"
        data-dragover={isDragOver}
        className={[
          'flex flex-col items-center justify-center gap-3 rounded-lg border-2 border-dashed p-12 transition-colors',
          isDragOver
            ? 'border-blue-500 bg-blue-50'
            : 'border-[#1b2c55]',
          disabled ? 'cursor-not-allowed opacity-50' : 'cursor-pointer hover:bg-gray-50',
        ].join(' ')}
      >
        <svg
          xmlns="http://www.w3.org/2000/svg"
          className="h-12 w-12 text-[#1b2c55]"
          fill="none"
          viewBox="0 0 24 24"
          stroke="currentColor"
          aria-hidden="true"
        >
          <path
            strokeLinecap="round"
            strokeLinejoin="round"
            strokeWidth={1.5}
            d="M7 16a4 4 0 01-.88-7.903A5 5 0 1115.9 6L16 6a5 5 0 011 9.9M15 13l-3-3m0 0l-3 3m3-3v12"
          />
        </svg>
        <p className="text-center text-sm text-gray-600">
          ลากไฟล์มาวางที่นี่ หรือ{' '}
          <span className="font-medium text-[#1b2c55]">คลิกเพื่อเลือกไฟล์</span>
        </p>
        <p className="text-xs text-gray-400">รองรับ .xlsx และ .csv</p>
      </div>

      <input
        ref={inputRef}
        type="file"
        accept=".xlsx,.csv"
        className="hidden"
        onChange={onInputChange}
        disabled={disabled}
        data-testid="file-input"
      />

      {error && (
        <p role="alert" className="mt-2 text-sm text-red-600">
          {error}
        </p>
      )}
    </div>
  );
}
