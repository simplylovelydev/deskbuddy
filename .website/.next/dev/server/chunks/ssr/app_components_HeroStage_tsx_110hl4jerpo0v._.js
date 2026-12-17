module.exports=["[project]/app/components/HeroStage.tsx [app-ssr] (ecmascript)",((__turbopack_context__) => {
"use strict";

__turbopack_context__.s([
    "HeroStage",
    ()=>HeroStage
]);
var __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__ = __turbopack_context__.i("[project]/node_modules/next/dist/server/route-modules/app-page/vendored/ssr/react-jsx-dev-runtime.js [app-ssr] (ecmascript)");
var __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__ = __turbopack_context__.i("[project]/node_modules/next/dist/server/route-modules/app-page/vendored/ssr/react.js [app-ssr] (ecmascript)");
"use client";
;
;
const POSES = [
    {
        id: "idle",
        label: "IDLE"
    },
    {
        id: "walk",
        label: "WALK"
    },
    {
        id: "sit",
        label: "SIT"
    },
    {
        id: "dance",
        label: "DANCE"
    },
    {
        id: "music",
        label: "MUSIC"
    },
    {
        id: "surprised",
        label: "ALERT"
    },
    {
        id: "kiss",
        label: "GG"
    }
];
function HeroStage() {
    const [companion, setCompanion] = (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useState"])("bf");
    const [pose, setPose] = (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useState"])("idle");
    const [walkStep, setWalkStep] = (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useState"])(0);
    (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["useEffect"])(()=>{
        if (pose !== "walk") return;
        const timer = window.setInterval(()=>{
            setWalkStep((prev)=>prev === 0 ? 1 : 0);
        }, 240);
        return ()=>window.clearInterval(timer);
    }, [
        pose
    ]);
    const basePath = companion === "gf" ? "/sprites" : "/sprites/bf";
    const activeSprite = pose === "walk" ? `${basePath}/walk${walkStep === 0 ? "1" : "2"}.png` : `${basePath}/${pose}.png`;
    return /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("div", {
        className: "flex flex-col items-center gap-3",
        children: [
            /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("div", {
                className: "flex items-center gap-1 rounded-full border-2 border-[#2894a8] bg-white p-1",
                children: [
                    "gf",
                    "bf"
                ].map((mode)=>/*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("button", {
                        type: "button",
                        onClick: ()=>setCompanion(mode),
                        className: `rounded-full px-4 py-1.5 font-pixel text-[9px] uppercase transition ${companion === mode ? "bg-[#2894a8] text-[#c7f23a]" : "text-[#2894a8] hover:bg-[#e8f5f8]"}`,
                        children: mode === "gf" ? "GF SPRITE" : "BF SPRITE"
                    }, mode, false, {
                        fileName: "[project]/app/components/HeroStage.tsx",
                        lineNumber: 42,
                        columnNumber: 11
                    }, this))
            }, void 0, false, {
                fileName: "[project]/app/components/HeroStage.tsx",
                lineNumber: 40,
                columnNumber: 7
            }, this),
            /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("div", {
                className: "flex flex-wrap justify-center gap-1.5",
                children: POSES.map((item)=>/*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("button", {
                        type: "button",
                        onClick: ()=>setPose(item.id),
                        className: `rounded-lg border-2 px-2.5 py-1.5 font-pixel text-[8px] transition ${pose === item.id ? "border-[#2894a8] bg-[#c7f23a] text-[#145c6a]" : "border-[#2894a8] bg-white text-[#1f7b8c] hover:bg-[#e8f5f8]"}`,
                        children: item.label
                    }, item.id, false, {
                        fileName: "[project]/app/components/HeroStage.tsx",
                        lineNumber: 60,
                        columnNumber: 11
                    }, this))
            }, void 0, false, {
                fileName: "[project]/app/components/HeroStage.tsx",
                lineNumber: 58,
                columnNumber: 7
            }, this),
            /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("span", {
                className: "font-pixel text-[8px] text-[#145c6a]",
                children: [
                    "ACTIVE: ",
                    companion.toUpperCase(),
                    "::",
                    pose.toUpperCase(),
                    " (",
                    /*#__PURE__*/ (0, __TURBOPACK__imported__module__$5b$project$5d2f$node_modules$2f$next$2f$dist$2f$server$2f$route$2d$modules$2f$app$2d$page$2f$vendored$2f$ssr$2f$react$2d$jsx$2d$dev$2d$runtime$2e$js__$5b$app$2d$ssr$5d$__$28$ecmascript$29$__["jsxDEV"])("button", {
                        type: "button",
                        onClick: ()=>setPose((current)=>current === "idle" ? "dance" : "idle"),
                        className: "underline hover:text-[#2894a8]",
                        children: activeSprite.split("/").pop()
                    }, void 0, false, {
                        fileName: "[project]/app/components/HeroStage.tsx",
                        lineNumber: 78,
                        columnNumber: 9
                    }, this),
                    ")"
                ]
            }, void 0, true, {
                fileName: "[project]/app/components/HeroStage.tsx",
                lineNumber: 76,
                columnNumber: 7
            }, this)
        ]
    }, void 0, true, {
        fileName: "[project]/app/components/HeroStage.tsx",
        lineNumber: 38,
        columnNumber: 5
    }, this);
}
})];

//# sourceMappingURL=app_components_HeroStage_tsx_110hl4jerpo0v._.js.map