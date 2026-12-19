import { Outlet } from 'react-router-dom';
import PublicNavbar from './PublicNavbar.tsx';
import Footer from './Footer'; // we'll create this later; temporarily comment out if needed

export default function PublicLayout() {
  return (
    <div className="min-h-screen bg-white text-slate-900">
      <PublicNavbar />
      <main>
        <Outlet />
      </main>
      <Footer />
    </div>
  );
}
