import Sidebar from './Sidebar';
import TopBar from './TopBar';

interface GlobalLayoutProps {
  children: React.ReactNode;
  userName?: string;
}

export default function GlobalLayout({ children, userName }: GlobalLayoutProps) {
  return (
    <div className="flex min-h-screen">
      <Sidebar />
      <div className="flex flex-col flex-1 min-w-0">
        <TopBar userName={userName} />
        <main className="flex-1 p-6 bg-gray-50">{children}</main>
      </div>
    </div>
  );
}
