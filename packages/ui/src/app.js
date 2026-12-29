const AREAS = ["network", "updates", "hardening", "identity", "visibility", "custom"];

let statusCache = null;
let activePanel = "network";

async function getJSON(path) {
  const res = await fetch(path, { cache: "no-store" });
  if (!res.ok) throw new Error(`${path} → ${res.status}`);
  return res.json();
}

function lightClass(state) {
  if (state === "ok") return "state-ok";
  if (state === "bad") return "state-bad";
  return "state-warn";
}

function renderLights(lights) {
  const root = document.getElementById("lights");
  root.innerHTML = AREAS.map((name) => {
    const state = (lights && lights[name]) || "warn";
    return `<article class="light"><div class="name">${name}</div><div class="state ${lightClass(state)}">${state}</div></article>`;
  }).join("");
}

function pretty(obj) {
  return JSON.stringify(obj, null, 2);
}

function renderPanel(name, data) {
  const panel = document.getElementById("panel");
  const block = data[name] || {};
  const titles = {
    network: "Network",
    updates: "Updates & integrity",
    hardening: "Hardening",
    identity: "Secrets & identity",
    visibility: "Threat visibility",
    custom: "Custom settings",
  };
  panel.innerHTML = `<h2>${titles[name] || name}</h2><pre>${pretty(block)}</pre>`;
}

async function refresh() {
  const healthEl = document.getElementById("health");
  const summaryEl = document.getElementById("summary-status");
  try {
    const health = await getJSON("/api/health");
    healthEl.textContent = health.ok ? "Agent healthy" : "Agent reported not ok";
    statusCache = await getJSON("/api/status");

    // Update summary status
    const summary = statusCache.summary || {};
    const summaryText = `${summary.ok}/${summary.totalAreas} areas · ${summary.warn} warnings`;
    summaryEl.textContent = summaryText;
    summaryEl.className = `state-${summary.overall || "warn"}`;

    renderLights(statusCache.lights);
    renderPanel(activePanel, statusCache);
    const profile = statusCache.profile && statusCache.profile.profile;
    if (profile) {
      document.getElementById("desired-profile").value = profile;
    }
    document.getElementById("desired-out").textContent = pretty(
      statusCache.desired || {}
    );
  } catch (err) {
    healthEl.textContent = String(err);
    summaryEl.textContent = "error";
  }
}

document.querySelectorAll(".tabs button").forEach((btn) => {
  btn.addEventListener("click", () => {
    document.querySelectorAll(".tabs button").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    activePanel = btn.dataset.panel;
    if (statusCache) renderPanel(activePanel, statusCache);
  });
});

document.getElementById("refresh").addEventListener("click", refresh);

document.getElementById("save-desired").addEventListener("click", async () => {
  const profile = document.getElementById("desired-profile").value;
  const body = {
    version: 1,
    profile,
    updatedAt: new Date().toISOString(),
  };
  const res = await fetch("/api/desired", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
  const json = await res.json();
  document.getElementById("desired-out").textContent = pretty(json);
  await refresh();
});

refresh();
setInterval(refresh, 15000);
