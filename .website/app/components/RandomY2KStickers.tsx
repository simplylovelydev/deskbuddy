export function RandomY2KStickers() {
  return (
    <div className="pointer-events-none absolute inset-0 overflow-hidden z-10">
      {/* Upper-left: Acid-lime pixel star */}
      <svg
        viewBox="0 0 16 16"
        width={36}
        height={36}
        className="pixel-art sprite-clean anim-bob absolute top-[18%] left-[8%]"
        style={{ width: 36, height: 36, animationDuration: "2.1s", animationDelay: "0.2s" }}
        shapeRendering="crispEdges"
      >
        <path
          fill="#c7f23a"
          stroke="#145c6a"
          strokeWidth="1"
          d="M8 1l2 4 4 1-3 3 1 4-4-2-4 2 1-4-3-3 4-1 2-4z"
        />
      </svg>

      {/* Upper-left secondary: Sparking cross */}
      <svg
        viewBox="0 0 8 8"
        width={20}
        height={20}
        className="pixel-art anim-spark absolute top-[28%] left-[16%]"
        style={{ width: 20, height: 20, animationDuration: "1.3s", animationDelay: "0.7s" }}
        shapeRendering="crispEdges"
      >
        <path fill="#ffffff" d="M3 0h2v3h3v2H5v3H3V5H0V3h3V0z" />
      </svg>

      {/* Upper-right: Pixel heart */}
      <svg
        viewBox="0 0 16 16"
        width={36}
        height={36}
        className="pixel-art sprite-clean anim-bob absolute top-[20%] right-[8%]"
        style={{ width: 36, height: 36, animationDuration: "2.8s", animationDelay: "1.1s" }}
        shapeRendering="crispEdges"
      >
        <path
          fill="#ff5c93"
          d="M3 3h3v1h1v1h2V4h1V3h3v1h1v4h-1v1h-1v1h-1v1h-1v1H9v1H7v-1H6v-1H5v-1H4V9H3V8H2V4h1V3z"
        />
        <rect x="4" y="4" width="2" height="1" fill="#ffd1e1" />
      </svg>

      {/* Upper-right secondary: Sparking star */}
      <svg
        viewBox="0 0 8 8"
        width={20}
        height={20}
        className="pixel-art anim-spark absolute top-[30%] right-[15%]"
        style={{ width: 20, height: 20, animationDuration: "1.9s", animationDelay: "0.3s" }}
        shapeRendering="crispEdges"
      >
        <path fill="#c7f23a" d="M3 0h2v3h3v2H5v3H3V5H0V3h3V0z" />
      </svg>

      {/* Lower-center-left: Retro cursor */}
      <svg
        viewBox="0 0 16 16"
        width={32}
        height={32}
        className="pixel-art sprite-clean anim-bob absolute top-[62%] left-[35%]"
        style={{ width: 32, height: 32, animationDuration: "2.6s", animationDelay: "1.4s" }}
        shapeRendering="crispEdges"
      >
        <path
          fill="#ffffff"
          stroke="#145c6a"
          strokeWidth="1"
          d="M3 2v11l3-3 2 4 2-1-2-4h4L3 2z"
        />
      </svg>

      {/* Mid-left: Pixel cloud */}
      <svg
        viewBox="0 0 20 12"
        width={52}
        height={32}
        className="pixel-art sprite-clean anim-bob absolute top-[54%] left-[5%]"
        style={{ width: 52, height: 32, animationDuration: "3.1s", animationDelay: "0.6s" }}
        shapeRendering="crispEdges"
      >
        <path
          fill="#ffffff"
          stroke="#2894a8"
          strokeWidth="1"
          d="M4 10h12a3 3 0 0 0 0-6 4 4 0 0 0-7-2 3 3 0 0 0-5 3 2.5 2.5 0 0 0 0 5z"
        />
      </svg>

      {/* Mid-right: Music note */}
      <svg
        viewBox="0 0 16 16"
        width={36}
        height={36}
        className="pixel-art sprite-clean anim-bob absolute top-[58%] right-[6%]"
        style={{ width: 36, height: 36, animationDuration: "2.2s", animationDelay: "0.9s" }}
        shapeRendering="crispEdges"
      >
        <path
          fill="#2894a8"
          d="M6 3h7v2H8v6H4V9h2V3zm5 2h2v7H9v-2h2V5z"
        />
        <rect x="11" y="3" width="2" height="2" fill="#c7f23a" />
      </svg>

      {/* Lower-right: Pixel floppy disk */}
      <svg
        viewBox="0 0 16 16"
        width={36}
        height={36}
        className="pixel-art sprite-clean anim-bob absolute bottom-[18%] right-[14%]"
        style={{ width: 36, height: 36, animationDuration: "2.9s", animationDelay: "1.7s" }}
        shapeRendering="crispEdges"
      >
        <rect x="2" y="2" width="12" height="12" fill="#2894a8" />
        <rect x="4" y="2" width="8" height="4" fill="#e8f5f8" />
        <rect x="8" y="3" width="2" height="2" fill="#145c6a" />
        <rect x="4" y="8" width="8" height="5" fill="#c7f23a" />
      </svg>

      {/* Staggered sparks */}
      <svg
        viewBox="0 0 8 8"
        width={16}
        height={16}
        className="pixel-art anim-spark absolute bottom-[14%] left-[12%]"
        style={{ width: 16, height: 16, animationDuration: "1.5s", animationDelay: "0.4s" }}
        shapeRendering="crispEdges"
      >
        <path fill="#ff5c93" d="M3 0h2v3h3v2H5v3H3V5H0V3h3V0z" />
      </svg>

      <svg
        viewBox="0 0 8 8"
        width={16}
        height={16}
        className="pixel-art anim-spark absolute bottom-[10%] right-[26%]"
        style={{ width: 16, height: 16, animationDuration: "2.0s", animationDelay: "1.2s" }}
        shapeRendering="crispEdges"
      >
        <path fill="#c7f23a" d="M3 0h2v3h3v2H5v3H3V5H0V3h3V0z" />
      </svg>
    </div>
  );
}