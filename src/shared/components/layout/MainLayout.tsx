'use client';

import React from 'react';

interface MainLayoutProps {
    children: React.ReactNode;
}

export function MainLayout({ children }: MainLayoutProps) {
    return (
        <div className="min-h-screen flex flex-col relative overflow-hidden">
            {/* Background Noise / Grain */}
            <div className="bg-noise" />

            {/* Navigation */}
            <nav className="glass-nav h-20 px-6 flex items-center justify-between">
                <div className="flex items-center gap-3">
                    <div className="w-10 h-10 rounded-clay-sm bg-gradient-to-br from-brand-blue to-brand-purple shadow-clay-sm" />
                    <span className="text-2xl font-bold tracking-tight text-white font-heading">
                        BTL <span className="text-brand-cyan">SaaS</span>
                    </span>
                </div>

                <div className="hidden md:flex items-center gap-8">
                    <a href="#" className="font-medium text-slate-300 hover:text-white transition-colors">Features</a>
                    <a href="#" className="font-medium text-slate-300 hover:text-white transition-colors">Pricing</a>
                    <a href="#" className="font-medium text-slate-300 hover:text-white transition-colors">Docs</a>
                    <button className="btn-premium py-2 px-6">
                        Get Started
                    </button>
                </div>
            </nav>

            <main className="flex-grow flex flex-col relative z-10">
                {children}
            </main>

            <footer className="py-12 px-6 border-t border-slate-800/50 text-center text-slate-500">
                <p>© 2026 BTL SaaS Factory. Built for high-performance field operations.</p>
            </footer>
        </div>
    );
}
