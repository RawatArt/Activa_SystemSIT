'use client';

interface TopBarProps {
  userName?: string;
}

export default function TopBar({ userName = 'ผู้ใช้งาน' }: TopBarProps) {
  const handleLogout = () => {
    // TODO: clear session cookie and redirect to /login
    window.location.href = '/login';
  };

  return (
    <header className="flex items-center justify-end gap-4 h-14 px-6 bg-white border-b border-gray-200 shrink-0">
      <span className="text-sm text-gray-700">{userName}</span>
      <button
        onClick={handleLogout}
        className="text-sm text-navy hover:underline font-medium"
      >
        ออกจากระบบ
      </button>
    </header>
  );
}
