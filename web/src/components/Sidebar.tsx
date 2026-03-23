'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';

const NAV_ITEMS = [
  { label: 'กล่องรับกิจกรรม', href: '/teacher/inbox' },
  { label: 'จัดการนักเรียน', href: '/teacher/students' },
  { label: 'ตั้งค่าระบบ', href: '/admin/setup' },
];

export default function Sidebar() {
  const pathname = usePathname();

  return (
    <aside className="flex flex-col w-60 min-h-screen bg-navy text-white shrink-0">
      <div className="px-6 py-5 text-xl font-bold tracking-wide border-b border-white/10">
        Activa
      </div>
      <nav className="flex flex-col gap-1 p-3 flex-1">
        {NAV_ITEMS.map(({ label, href }) => {
          const isActive = pathname.startsWith(href);
          return (
            <Link
              key={href}
              href={href}
              className={`px-4 py-2.5 rounded-md text-sm font-medium transition-colors ${
                isActive
                  ? 'bg-orange text-white'
                  : 'text-white/80 hover:bg-white/10'
              }`}
            >
              {label}
            </Link>
          );
        })}
      </nav>
    </aside>
  );
}
