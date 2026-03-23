import '@testing-library/jest-dom';
import React from 'react';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import RejectModal from '@/src/components/teacher/RejectModal';

const defaultProps = {
  activityId: 'act-001',
  studentName: 'สมชาย ใจดี',
  onConfirm: jest.fn(),
  onClose: jest.fn(),
};

beforeEach(() => {
  jest.clearAllMocks();
});

describe('RejectModal', () => {
  it('renders the modal with student name', () => {
    render(<RejectModal {...defaultProps} />);
    expect(screen.getByText(/สมชาย ใจดี/)).toBeInTheDocument();
    expect(screen.getByRole('dialog')).toBeInTheDocument();
  });

  it('shows validation error when submitting with empty reject_reason', async () => {
    const user = userEvent.setup();
    render(<RejectModal {...defaultProps} />);

    await user.click(screen.getByRole('button', { name: /ยืนยันการปฏิเสธ/i }));

    await waitFor(() => {
      expect(
        screen.getByText('กรุณากรอกเหตุผลการปฏิเสธ'),
      ).toBeInTheDocument();
    });

    expect(defaultProps.onConfirm).not.toHaveBeenCalled();
  });

  it('shows validation error when reject_reason is whitespace only', async () => {
    const user = userEvent.setup();
    render(<RejectModal {...defaultProps} />);

    await user.type(screen.getByRole('textbox'), '   ');
    await user.click(screen.getByRole('button', { name: /ยืนยันการปฏิเสธ/i }));

    await waitFor(() => {
      expect(
        screen.getByText('กรุณากรอกเหตุผลการปฏิเสธ'),
      ).toBeInTheDocument();
    });

    expect(defaultProps.onConfirm).not.toHaveBeenCalled();
  });

  it('calls onConfirm with activityId and reason when form is valid', async () => {
    const user = userEvent.setup();
    const onConfirm = jest.fn().mockResolvedValue(undefined);
    render(<RejectModal {...defaultProps} onConfirm={onConfirm} />);

    await user.type(screen.getByRole('textbox'), 'ไม่ครบถ้วน');
    await user.click(screen.getByRole('button', { name: /ยืนยันการปฏิเสธ/i }));

    await waitFor(() => {
      expect(onConfirm).toHaveBeenCalledWith('act-001', 'ไม่ครบถ้วน');
    });
  });

  it('calls onClose when cancel button is clicked', async () => {
    const user = userEvent.setup();
    render(<RejectModal {...defaultProps} />);

    await user.click(screen.getByRole('button', { name: /ยกเลิก/i }));

    expect(defaultProps.onClose).toHaveBeenCalledTimes(1);
  });
});
