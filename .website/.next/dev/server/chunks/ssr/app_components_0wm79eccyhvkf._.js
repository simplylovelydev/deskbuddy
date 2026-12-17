(()=>{"use strict";module.exports=["[project]/app/components/Motion.tsx [app-ssr] (ecmascript)",((__turbopack_context__) => {


__turbopack_context__.s([
    "default",
    ()=>Motion
]);
var __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__ = __turbopack_context__.i("[project]/node_modules/next/dist/server/route-modules/app-page/vendored/ssr/react-jsx-dev-runtime.js [app-ssr] (ecmascript)");
var __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__ = __turbopack_context__.i("[project]/node_modules/next/dist/server/route-modules/app-page/vendored/ssr/react.js [app-ssr] (ecmascript)");
"use client";
;
;
function Motion() {
    const buddy = (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useRef"])(null);
    (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useEffect"])(()=>{
        let last = scrollY;
        let rest;
        const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;
        const scroll = ()=>{
            const el = buddy.current;
            const max = document.documentElement.scrollHeight - innerHeight;
            const x = scrollY / Math.max(1, max) * (document.documentElement.clientWidth - el.width);
            el.style.opacity = scrollY > 500 ? "1" : "0";
            el.style.transform = `translateX(${x}px) scaleX(${scrollY < last ? -1 : 1})`;
            if (!calm) el.src = `/sprites/web/bf/walk${Math.floor(scrollY / 40) % 2 + 1}.png`;
            last = scrollY;
            clearTimeout(rest);
            rest = setTimeout(()=>el.src = "/sprites/web/bf/idle.png", 160);
        };
        const light = (e)=>{
            const card = e.target.closest(".spot");
            if (!card) return;
            const r = card.getBoundingClientRect();
            card.style.setProperty("--x", `${e.clientX - r.left}px`);
            card.style.setProperty("--y", `${e.clientY - r.top}px`);
        };
        addEventListener("scroll", scroll, {
            passive: true
        });
        addEventListener("pointermove", light);
        return ()=>{
            clearTimeout(rest);
            removeEventListener("scroll", scroll);
            removeEventListener("pointermove", light);
        };
    }, []);
    return /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("img", {
        ref: buddy,
        src: "/sprites/web/bf/idle.png",
        alt: "",
        width: 105,
        height: 83,
        className: "pixelated pointer-events-none fixed bottom-0 left-0 z-10 opacity-0 transition-opacity"
    }, void 0, false, {
        fileName: "[project]/app/components/Motion.tsx",
        lineNumber: 40,
        columnNumber: 10
    }, this);
}
}),"[project]/app/components/SpriteStage.tsx [app-ssr] (ecmascript)",((__turbopack_context__) => {


__turbopack_context__.s([
    "default",
    ()=>SpriteStage
]);
var __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__ = __turbopack_context__.i("[project]/node_modules/next/dist/server/route-modules/app-page/vendored/ssr/react-jsx-dev-runtime.js [app-ssr] (ecmascript)");
var __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__ = __turbopack_context__.i("[project]/node_modules/next/dist/server/route-modules/app-page/vendored/ssr/react.js [app-ssr] (ecmascript)");
"use client";
;
;
const WHO = [
    "gf",
    "bf"
];
const STATES = [
    "idle",
    "walk",
    "sit",
    "dance",
    "music",
    "kiss",
    "surprised"
];
const FRAMES = [
    "idle",
    "walk1",
    "walk2",
    "sit",
    "dance",
    "music",
    "kiss",
    "surprised"
];
function SpriteStage() {
    const [who, setWho] = (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useState"])("gf");
    const [state, setState] = (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useState"])("idle");
    const [step, setStep] = (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useState"])(1);
    const [moving, setMoving] = (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useState"])(false);
    const stage = (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useRef"])(null);
    const body = (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useRef"])(null);
    const pos = (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useRef"])({
        x: 0,
        target: 0,
        dir: 1
    });
    // ease toward the cursor, or pace from side to side in "walk"
    (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useEffect"])(()=>{
        let id = 0;
        const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;
        const tick = (time)=>{
            const p = pos.current;
            const half = Math.max(0, (stage.current.clientWidth - 180) / 2);
            if (state === "walk" && !calm) p.target = Math.sin(time / 1800) * half;
            const d = Math.max(-half, Math.min(half, p.target)) - p.x;
            const go = !calm && (state === "idle" || state === "walk") && Math.abs(d) > 3;
            if (go) {
                p.x += Math.sign(d) * Math.min(Math.abs(d) * 0.08, 5);
                p.dir = Math.sign(d);
            }
            body.current.style.transform = `translateX(${p.x}px) scaleX(${go ? p.dir : 1})`;
            setMoving(go);
            id = requestAnimationFrame(tick);
        };
        id = requestAnimationFrame(tick);
        return ()=>cancelAnimationFrame(id);
    }, [
        state
    ]);
    (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useEffect"])(()=>{
        if (!moving) return;
        const t = setInterval(()=>setStep((s)=>s === 1 ? 2 : 1), 180);
        return ()=>clearInterval(t);
    }, [
        moving
    ]);
    const frame = moving ? `walk${step}` : state === "walk" ? "idle" : state;
    return /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("div", {
        className: "overflow-hidden rounded-2xl border border-line bg-[#3d5560] shadow-2xl shadow-black/40",
        children: [
            /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("div", {
                className: "flex items-center justify-between border-b border-line bg-black/30 px-4 py-2 backdrop-blur",
                children: [
                    /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("span", {
                        className: "text-xs font-medium",
                        children: "Deskbuddy"
                    }, void 0, false, {
                        fileName: "[project]/app/components/SpriteStage.tsx",
                        lineNumber: 53,
                        columnNumber: 9
                    }, this),
                    /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("div", {
                        role: "group",
                        "aria-label": "Companion",
                        className: "relative grid grid-cols-2 rounded-lg bg-black/35 p-0.5",
                        children: [
                            /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("span", {
                                "aria-hidden": true,
                                className: `absolute inset-y-0.5 left-0.5 w-[calc(50%-2px)] rounded-md bg-white/20 transition-transform duration-300 ease-spring ${who === "bf" ? "translate-x-full" : ""}`
                            }, void 0, false, {
                                fileName: "[project]/app/components/SpriteStage.tsx",
                                lineNumber: 55,
                                columnNumber: 11
                            }, this),
                            WHO.map((w)=>/*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("button", {
                                    "aria-pressed": who === w,
                                    onClick: ()=>setWho(w),
                                    className: "relative px-4 py-1.5 font-pixel text-[9px]",
                                    children: w.toUpperCase()
                                }, w, false, {
                                    fileName: "[project]/app/components/SpriteStage.tsx",
                                    lineNumber: 57,
                                    columnNumber: 13
                                }, this))
                        ]
                    }, void 0, true, {
                        fileName: "[project]/app/components/SpriteStage.tsx",
                        lineNumber: 54,
                        columnNumber: 9
                    }, this)
                ]
            }, void 0, true, {
                fileName: "[project]/app/components/SpriteStage.tsx",
                lineNumber: 52,
                columnNumber: 7
            }, this),
            /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("button", {
                ref: stage,
                onPointerMove: (e)=>{
                    const r = e.currentTarget.getBoundingClientRect();
                    pos.current.target = e.clientX - r.left - r.width / 2;
                },
                onClick: ()=>setState(state === "surprised" ? "idle" : "surprised"),
                "aria-label": `Poke the ${who.toUpperCase()} companion`,
                className: "relative flex h-80 w-full touch-pan-y items-end justify-center pb-5",
                children: /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("div", {
                    ref: body,
                    children: /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("div", {
                        className: `relative h-[198px] w-[252px] ${moving ? "" : "breathe"}`,
                        children: [
                            /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("span", {
                                className: "absolute -bottom-1 left-1/2 h-3 w-24 -translate-x-1/2 rounded-[50%] bg-black/35 blur-[2px]"
                            }, void 0, false, {
                                fileName: "[project]/app/components/SpriteStage.tsx",
                                lineNumber: 76,
                                columnNumber: 13
                            }, this),
                            WHO.flatMap((w)=>FRAMES.map((f)=>/*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("img", {
                                        src: `/sprites/web/${w === "bf" ? "bf/" : ""}${f}.png`,
                                        alt: "",
                                        width: 420,
                                        height: 330,
                                        className: `pixelated absolute inset-0 size-full object-contain ${w !== who ? "translate-y-2 opacity-0 transition duration-300" : f === frame ? "opacity-100" : "opacity-0"}`
                                    }, w + f, false, {
                                        fileName: "[project]/app/components/SpriteStage.tsx",
                                        lineNumber: 79,
                                        columnNumber: 17
                                    }, this)))
                        ]
                    }, void 0, true, {
                        fileName: "[project]/app/components/SpriteStage.tsx",
                        lineNumber: 75,
                        columnNumber: 11
                    }, this)
                }, void 0, false, {
                    fileName: "[project]/app/components/SpriteStage.tsx",
                    lineNumber: 74,
                    columnNumber: 9
                }, this)
            }, void 0, false, {
                fileName: "[project]/app/components/SpriteStage.tsx",
                lineNumber: 64,
                columnNumber: 7
            }, this),
            /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("div", {
                className: "flex flex-wrap justify-center gap-1.5 border-t border-line bg-black/30 p-3",
                children: STATES.map((s)=>/*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("button", {
                        "aria-pressed": state === s,
                        onClick: ()=>setState(s),
                        className: "rounded-md border border-line border-b-2 px-2.5 py-1.5 font-pixel text-[8px] transition-transform ease-spring hover:-translate-y-0.5 active:translate-y-0 aria-pressed:bg-ink aria-pressed:text-bg",
                        children: s
                    }, s, false, {
                        fileName: "[project]/app/components/SpriteStage.tsx",
                        lineNumber: 95,
                        columnNumber: 11
                    }, this))
            }, void 0, false, {
                fileName: "[project]/app/components/SpriteStage.tsx",
                lineNumber: 93,
                columnNumber: 7
            }, this)
        ]
    }, void 0, true, {
        fileName: "[project]/app/components/SpriteStage.tsx",
        lineNumber: 51,
        columnNumber: 5
    }, this);
}
})];})()

//# sourceMappingURL=app_components_0wm79eccyhvkf._.js.map