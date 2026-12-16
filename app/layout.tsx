import './globals.css';
import type { Metadata } from 'next';
export const metadata: Metadata = { title: 'Priscy — Luxury Sandals', description: 'Step in style. Walk in luxury. Discover handcrafted sandals for every occasion.' };
export default function RootLayout({ children }: { children: React.ReactNode }) { return <html lang="en"><body>{children}</body></html>; }
