import '@testing-library/jest-dom';
import React from 'react';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import BulkCheckInModal from '@/src/components/teacher/BulkCheckInModal';
import type { CheckInPayload, Student } from '@/src/types';

function makeStudents(count: number): Student[] {
  return Array.from({ length: count }, (_, i) => ({
    id: `student-${i + 1}`,
    studentCode: `S${String(i + 1).padStart(5, '0')}`,
    name: `นักเรียน ${i + 1}`,
    classroom: '3/1',
  }));
}

const defaultProps = {
  students: makeStudents(40),
  onSubmit: jest.fn(),
  onClose: jest.fn(),
  isSubmitting: false,
};

beforeEach(() => {
  jest.clearAllMocks();
});

describe('BulkCheckInModal', () => {
  it('renders all students', () => {
    render(<BulkCheckInModal {...defaultProps} />);
    expect(screen.getByText('นักเรียน 1')).toBeInTheDocument();
    expect(screen.getByText('นักเรียน 40')).toBeInTheDocument();
  });

  it('defaults every student to "มาเรียน" (present)', () => {
    render(<BulkCheckInModal {...defaultProps} />);
    const presentRadios = screen.getAllByRole('radio', { name: /มาเรียน/i });
    expect(presentRadios).toHaveLength(40);
    presentRadios.forEach((radio) => {
      expect(radio).toBeChecked();
    });
  });

  /**
   * Property 3: ทุก student ต้องมี attendance status ใน payload เสมอ (ไม่มี student ที่หายไป)
   * Validates: Requirements — submit all 40 students as single JSON
   */
  it('Property 3: payload contains every student — no student is missing', async () => {
    const user = userEvent.setup();
    const onSubmit = jest.fn().mockResolvedValue(undefined);
    render(<BulkCheckInModal {...defaultProps} onSubmit={onSubmit} />);

    await user.click(screen.getByRole('button', { name: /บันทึกการเข้าเรียน/i }));

    await waitFor(() => {
      expect(onSubmit).toHaveBeenCalledTimes(1);
    });

    const payload: CheckInPayload = onSubmit.mock.calls[0][0];
    const allStudentIds = defaultProps.students.map((s) => s.id);
    const payloadIds = [
      ...payload.attendance_data.present,
      ...payload.attendance_data.absent,
      ...payload.attendance_data.leave,
      ...payload.attendance_data.sick,
    ];

    // Every student must appear exactly once
    expect(payloadIds).toHaveLength(allStudentIds.length);
    allStudentIds.forEach((id) => {
      expect(payloadIds).toContain(id);
    });
  });

  it('sends all 40 students as a single JSON payload', async () => {
    const user = userEvent.setup();
    const onSubmit = jest.fn().mockResolvedValue(undefined);
    render(<BulkCheckInModal {...defaultProps} onSubmit={onSubmit} />);

    await user.click(screen.getByRole('button', { name: /บันทึกการเข้าเรียน/i }));

    await waitFor(() => expect(onSubmit).toHaveBeenCalledTimes(1));

    // Must be called once (single JSON), not 40 times
    expect(onSubmit).toHaveBeenCalledTimes(1);
    const payload: CheckInPayload = onSubmit.mock.calls[0][0];
    expect(payload.attendance_data.present).toHaveLength(40);
  });

  it('reflects status changes in the payload', async () => {
    const user = userEvent.setup();
    const onSubmit = jest.fn().mockResolvedValue(undefined);
    render(<BulkCheckInModal {...defaultProps} onSubmit={onSubmit} />);

    // Change student-1 to absent
    const absentRadio = screen.getByRole('radio', { name: /นักเรียน 1 ขาด/i });
    await user.click(absentRadio);

    await user.click(screen.getByRole('button', { name: /บันทึกการเข้าเรียน/i }));

    await waitFor(() => expect(onSubmit).toHaveBeenCalledTimes(1));

    const payload: CheckInPayload = onSubmit.mock.calls[0][0];
    expect(payload.attendance_data.absent).toContain('student-1');
    expect(payload.attendance_data.present).not.toContain('student-1');
    // Total still equals 40
    const total =
      payload.attendance_data.present.length +
      payload.attendance_data.absent.length +
      payload.attendance_data.leave.length +
      payload.attendance_data.sick.length;
    expect(total).toBe(40);
  });

  it('calls onClose when cancel button is clicked', async () => {
    const user = userEvent.setup();
    render(<BulkCheckInModal {...defaultProps} />);

    await user.click(screen.getByRole('button', { name: /ยกเลิก/i }));

    expect(defaultProps.onClose).toHaveBeenCalledTimes(1);
  });

  it('disables buttons while submitting', () => {
    render(<BulkCheckInModal {...defaultProps} isSubmitting={true} />);
    expect(screen.getByRole('button', { name: /กำลังบันทึก/i })).toBeDisabled();
    expect(screen.getByRole('button', { name: /ยกเลิก/i })).toBeDisabled();
  });
});
