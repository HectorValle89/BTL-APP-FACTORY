'use client';

import { HeroSection } from '@/features/landing/components/HeroSection';

export default function HomePage() {
  return (
    <div className="flex flex-col">
      <HeroSection />
      {/* 
        Placeholder for future bento grid sections inspired by Design Mate 
        <BentoGrid />
        <FeaturesGrid />
      */}

      <section className="py-24 px-6 flex flex-col items-center justify-center text-center">
        <h2 className="text-4xl md:text-5xl font-black font-heading mb-6">
          Ready to scale your <span className="text-brand-purple">operations</span>?
        </h2>
        <p className="text-slate-400 max-w-2xl mb-12">
          Join the next generation of SaaS engineering. High performance,
          offline-first, and premium design by default.
        </p>
        <button className="btn-premium">
          Create Your Factory
        </button>
      </section>
    </div>
  );
}
