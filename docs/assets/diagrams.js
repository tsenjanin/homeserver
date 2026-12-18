// Turns ```mermaid code blocks into diagrams, and redraws them when the book's theme
// switches between light and dark. mermaid.min.js (12.4.1) is loaded before this file.
(() => {
  const html = document.documentElement;
  const isDark = () => ["navy", "coal", "ayu"].some((theme) => html.classList.contains(theme));

  const diagrams = [...document.querySelectorAll("code.language-mermaid")].map((code) => {
    const node = document.createElement("div");
    node.className = "mermaid";
    const source = code.textContent;
    code.closest("pre").replaceWith(node);
    return { node, source };
  });
  if (diagrams.length === 0) return;

  const draw = () => {
    mermaid.initialize({ startOnLoad: false, theme: isDark() ? "dark" : "default" });
    for (const { node, source } of diagrams) {
      node.removeAttribute("data-processed");
      node.textContent = source;
    }
    return mermaid.run({ nodes: diagrams.map(({ node }) => node) });
  };

  let dark = isDark();
  new MutationObserver(() => {
    if (isDark() === dark) return;
    dark = isDark();
    draw();
  }).observe(html, { attributes: true, attributeFilter: ["class"] });

  draw();
})();
