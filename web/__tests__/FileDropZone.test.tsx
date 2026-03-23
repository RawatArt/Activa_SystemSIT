import '@testing-library/jest-dom';
import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import FileDropZone from '@/src/components/admin/FileDropZone';

function makeFile(name: string, type: string, size = 1024): File {
  return new File(['x'.repeat(size)], name, { type });
}

function makeDragEvent(files: File[]): Partial<React.DragEvent<HTMLDivElement>> {
  return {
    preventDefault: jest.fn(),
    dataTransfer: { files: files as unknown as FileList } as DataTransfer,
  };
}

describe('FileDropZone — file type validation', () => {
  it('calls onFileSelect for a valid .xlsx file', () => {
    const onFileSelect = jest.fn();
    render(<FileDropZone onFileSelect={onFileSelect} />);

    const input = screen.getByTestId('file-input') as HTMLInputElement;
    const file = makeFile('data.xlsx', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    fireEvent.change(input, { target: { files: [file] } });

    expect(onFileSelect).toHaveBeenCalledWith(file);
    expect(screen.queryByRole('alert')).not.toBeInTheDocument();
  });

  it('calls onFileSelect for a valid .csv file', () => {
    const onFileSelect = jest.fn();
    render(<FileDropZone onFileSelect={onFileSelect} />);

    const input = screen.getByTestId('file-input') as HTMLInputElement;
    const file = makeFile('students.csv', 'text/csv');
    fireEvent.change(input, { target: { files: [file] } });

    expect(onFileSelect).toHaveBeenCalledWith(file);
    expect(screen.queryByRole('alert')).not.toBeInTheDocument();
  });

  it('rejects a .pdf file and shows error message', () => {
    const onFileSelect = jest.fn();
    render(<FileDropZone onFileSelect={onFileSelect} />);

    const input = screen.getByTestId('file-input') as HTMLInputElement;
    const file = makeFile('report.pdf', 'application/pdf');
    fireEvent.change(input, { target: { files: [file] } });

    expect(onFileSelect).not.toHaveBeenCalled();
    expect(screen.getByRole('alert')).toHaveTextContent('รองรับเฉพาะไฟล์ .xlsx และ .csv เท่านั้น');
  });

  it('rejects a .txt file and shows error message', () => {
    const onFileSelect = jest.fn();
    render(<FileDropZone onFileSelect={onFileSelect} />);

    const input = screen.getByTestId('file-input') as HTMLInputElement;
    const file = makeFile('notes.txt', 'text/plain');
    fireEvent.change(input, { target: { files: [file] } });

    expect(onFileSelect).not.toHaveBeenCalled();
    expect(screen.getByRole('alert')).toBeInTheDocument();
  });

  it('rejects a .png file dropped onto the zone', () => {
    const onFileSelect = jest.fn();
    render(<FileDropZone onFileSelect={onFileSelect} />);

    const zone = screen.getByTestId('file-drop-zone');
    const file = makeFile('photo.png', 'image/png');
    fireEvent.drop(zone, makeDragEvent([file]));

    expect(onFileSelect).not.toHaveBeenCalled();
    expect(screen.getByRole('alert')).toBeInTheDocument();
  });

  it('accepts a .xlsx file dropped onto the zone', () => {
    const onFileSelect = jest.fn();
    render(<FileDropZone onFileSelect={onFileSelect} />);

    const zone = screen.getByTestId('file-drop-zone');
    const file = makeFile('import.xlsx', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    fireEvent.drop(zone, makeDragEvent([file]));

    expect(onFileSelect).toHaveBeenCalledWith(file);
  });

  it('clears error when a valid file is selected after an invalid one', () => {
    const onFileSelect = jest.fn();
    render(<FileDropZone onFileSelect={onFileSelect} />);

    const input = screen.getByTestId('file-input') as HTMLInputElement;

    fireEvent.change(input, { target: { files: [makeFile('bad.pdf', 'application/pdf')] } });
    expect(screen.getByRole('alert')).toBeInTheDocument();

    fireEvent.change(input, { target: { files: [makeFile('good.csv', 'text/csv')] } });
    expect(screen.queryByRole('alert')).not.toBeInTheDocument();
  });
});

describe('FileDropZone — drag state transitions', () => {
  it('sets data-dragover=true on dragover and false on dragleave', () => {
    render(<FileDropZone onFileSelect={jest.fn()} />);
    const zone = screen.getByTestId('file-drop-zone');

    fireEvent.dragOver(zone, { preventDefault: jest.fn() });
    expect(zone).toHaveAttribute('data-dragover', 'true');

    fireEvent.dragLeave(zone, { preventDefault: jest.fn() });
    expect(zone).toHaveAttribute('data-dragover', 'false');
  });

  it('resets data-dragover to false after drop', () => {
    render(<FileDropZone onFileSelect={jest.fn()} />);
    const zone = screen.getByTestId('file-drop-zone');

    fireEvent.dragOver(zone, { preventDefault: jest.fn() });
    expect(zone).toHaveAttribute('data-dragover', 'true');

    const file = makeFile('data.csv', 'text/csv');
    fireEvent.drop(zone, makeDragEvent([file]));
    expect(zone).toHaveAttribute('data-dragover', 'false');
  });

  it('does not set data-dragover when disabled', () => {
    render(<FileDropZone onFileSelect={jest.fn()} disabled />);
    const zone = screen.getByTestId('file-drop-zone');

    fireEvent.dragOver(zone, { preventDefault: jest.fn() });
    expect(zone).toHaveAttribute('data-dragover', 'false');
  });

  it('does not call onFileSelect when disabled and file is dropped', () => {
    const onFileSelect = jest.fn();
    render(<FileDropZone onFileSelect={onFileSelect} disabled />);
    const zone = screen.getByTestId('file-drop-zone');

    const file = makeFile('data.csv', 'text/csv');
    fireEvent.drop(zone, makeDragEvent([file]));

    expect(onFileSelect).not.toHaveBeenCalled();
  });
});
