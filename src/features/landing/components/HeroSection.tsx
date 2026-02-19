'use client';

import React, { Suspense } from 'react';
import { motion } from 'framer-motion';
import { Canvas } from '@react-three/fiber';
import { Float, MeshDistortMaterial, Sphere, OrbitControls, ContactShadows } from '@react-three/drei';
import { ChevronRight, Play } from 'lucide-react';

function AnimatedSphere() {
    return (
        <Float speed={1.5} rotationIntensity={2} floatIntensity={2}>
            <Sphere args={[1, 100, 200]} scale={2.4}>
                <MeshDistortMaterial
                    color="#3B82F6"
                    attach="material"
                    distort={0.4}
                    speed={2}
                    roughness={0.1}
                    metalness={0.8}
                />
            </Sphere>
        </Float>
    );
}

export function HeroSection() {
    return (
        <section className="relative min-h-[90vh] flex items-center px-6 py-20 overflow-hidden">
            <div className="container mx-auto grid grid-cols-1 lg:grid-cols-2 gap-12 items-center">

                {/* Text Content */}
                <motion.div
                    initial={{ opacity: 0, x: -50 }}
                    animate={{ opacity: 1, x: 0 }}
                    transition={{ duration: 0.8, ease: "easeOut" }}
                    className="z-20"
                >
                    <div className="inline-flex items-center gap-2 px-4 py-2 rounded-clay-full bg-slate-900/50 border border-slate-800 text-brand-cyan text-sm font-bold mb-6">
                        <span className="relative flex h-2 w-2">
                            <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-cyan-400 opacity-75"></span>
                            <span className="relative inline-flex rounded-full h-2 w-2 bg-cyan-500"></span>
                        </span>
                        V3 SaaS Factory Active
                    </div>

                    <h1 className="text-6xl md:text-8xl font-black font-heading leading-tight mb-8">
                        Build <span className="text-gradient-gold">Faster</span>.<br />
                        Operate <span className="text-brand-blue">Better</span>.
                    </h1>

                    <p className="text-xl text-slate-400 max-w-lg mb-12 leading-relaxed">
                        The ultimate SaaS platform for field operations. Atomic daily assignments,
                        offline-first synchronization, and premium AI-driven insights.
                    </p>

                    <div className="flex flex-wrap gap-4">
                        <button className="btn-premium">
                            Start Building <ChevronRight className="w-5 h-5" />
                        </button>
                        <button className="px-8 py-4 rounded-clay-full font-bold border border-slate-700 hover:bg-slate-900 transition-all flex items-center gap-2">
                            <Play className="w-5 h-5 fill-current" /> Watch Demo
                        </button>
                    </div>
                </motion.div>

                {/* 3D Visual Section */}
                <motion.div
                    initial={{ opacity: 0, scale: 0.8 }}
                    animate={{ opacity: 1, scale: 1 }}
                    transition={{ duration: 1, delay: 0.2 }}
                    className="relative h-[500px] lg:h-[700px] z-10"
                >
                    <div className="absolute inset-0 bg-gradient-to-tr from-brand-blue/20 to-brand-purple/20 blur-3xl rounded-full" />
                    <Canvas camera={{ position: [0, 0, 8], fov: 35 }}>
                        <ambientLight intensity={0.5} />
                        <spotLight position={[10, 10, 10]} angle={0.15} penumbra={1} />
                        <pointLight position={[-10, -10, -10]} />

                        <Suspense fallback={null}>
                            <AnimatedSphere />
                            <ContactShadows
                                position={[0, -3, 0]}
                                opacity={0.4}
                                scale={10}
                                blur={2.5}
                                far={4.5}
                            />
                        </Suspense>

                        <OrbitControls enableZoom={false} />
                    </Canvas>
                </motion.div>
            </div>

            {/* Decorative Blur Blobs */}
            <div className="absolute top-1/4 -right-20 w-96 h-96 bg-brand-purple/20 blur-[120px] rounded-full pointer-events-none" />
            <div className="absolute -bottom-20 -left-20 w-96 h-96 bg-brand-blue/20 blur-[120px] rounded-full pointer-events-none" />
        </section>
    );
}
