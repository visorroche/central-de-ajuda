import { apiInitializer } from "discourse/lib/api";

const AURORA_HTML = `
  <div class="oliviia-aurora oliviia-aurora--light oliviia-aurora--fade" aria-hidden="true">
    <span class="aurora-blob b3"></span>
    <span class="aurora-ribbon r1"></span>
    <span class="aurora-ribbon r2"></span>
    <span class="aurora-ribbon r3"></span>
    <span class="aurora-blob b2"></span>
    <span class="aurora-ribbon r4"></span>
    <span class="aurora-blob b1"></span>
  </div>
`;

function injectAurora() {
  document.querySelectorAll(".welcome-banner").forEach((el) => {
    if (el.querySelector(".oliviia-aurora")) {
      return;
    }
    el.classList.add("oliviia-aurora-host", "oliviia-aurora-host--light");
    el.insertAdjacentHTML("afterbegin", AURORA_HTML);
  });
}

export default apiInitializer((api) => {
  injectAurora();
  api.onPageChange(injectAurora);
});
