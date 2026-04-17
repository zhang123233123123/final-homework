<template>
  <div class="home">
    <ShaderBackground />

    <div class="home-inner">
      <div class="home-header">
        <h1 class="page-title">选择您的组织身份</h1>
        <p class="page-description">本系统由三个组织构成的联盟链网络共同维护</p>
      </div>

      <div class="home-cards">
        <router-link to="/realty-agency" class="glass-card">
          <div class="card-glow glow-blue" />
          <div class="card-icon"><HomeOutlined /></div>
          <div class="card-title">不动产登记机构</div>
          <div class="card-org">Org 1</div>
          <div class="card-description">负责房产信息的登记</div>
          <div class="card-arrow">→</div>
        </router-link>

        <router-link to="/trading-platform" class="glass-card">
          <div class="card-glow glow-purple" />
          <div class="card-icon"><ShopOutlined /></div>
          <div class="card-title">交易平台</div>
          <div class="card-org">Org 3</div>
          <div class="card-description">负责生成交易信息</div>
          <div class="card-arrow">→</div>
        </router-link>

        <router-link to="/bank" class="glass-card">
          <div class="card-glow glow-rose" />
          <div class="card-icon"><BankOutlined /></div>
          <div class="card-title">银行</div>
          <div class="card-org">Org 2</div>
          <div class="card-description">负责交易的完成确认</div>
          <div class="card-arrow">→</div>
        </router-link>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { HomeOutlined, ShopOutlined, BankOutlined } from '@ant-design/icons-vue';
</script>

<style scoped>
.home {
  position: relative;
  height: 100vh;
  overflow: hidden;
}

/* Content layer sits above the WebGL canvas */
.home-inner {
  position: relative;
  z-index: 1;
  height: 100%;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 40px;
  padding: 24px;
}

/* ── Header ─────────────────────────────── */
.home-header {
  text-align: center;
}

.page-title {
  font-size: 32px;
  font-weight: 600;
  color: #fff;
  margin: 0 0 8px;
  letter-spacing: 0.02em;
  text-shadow: 0 2px 16px rgba(0, 0, 0, 0.4);
}

.page-description {
  font-size: 15px;
  color: rgba(255, 255, 255, 0.55);
  margin: 0;
  letter-spacing: 0.01em;
}

/* ── Cards grid ─────────────────────────── */
.home-cards {
  display: flex;
  gap: 24px;
  width: 100%;
  max-width: 960px;
}

/* ── Glass card ─────────────────────────── */
.glass-card {
  position: relative;
  flex: 1;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 10px;
  padding: 40px 28px 32px;
  border-radius: 20px;
  /* glass effect */
  background: rgba(255, 255, 255, 0.07);
  backdrop-filter: blur(18px) saturate(1.4);
  -webkit-backdrop-filter: blur(18px) saturate(1.4);
  border: 1px solid rgba(255, 255, 255, 0.14);
  box-shadow: 0 8px 32px rgba(0, 0, 0, 0.28), inset 0 1px 0 rgba(255,255,255,0.12);
  text-decoration: none;
  overflow: hidden;
  transition: transform 0.3s ease, box-shadow 0.3s ease, background 0.3s ease;
  cursor: pointer;
}

.glass-card:hover {
  transform: translateY(-6px);
  background: rgba(255, 255, 255, 0.12);
  box-shadow: 0 16px 48px rgba(0, 0, 0, 0.36), inset 0 1px 0 rgba(255,255,255,0.18);
}

.glass-card:hover .card-arrow {
  opacity: 1;
  transform: translateX(4px);
}

/* Colored ambient glow behind each card */
.card-glow {
  position: absolute;
  width: 180px;
  height: 180px;
  border-radius: 50%;
  filter: blur(60px);
  opacity: 0.28;
  top: -40px;
  left: 50%;
  transform: translateX(-50%);
  pointer-events: none;
}
.glow-blue   { background: #5b9fff; }
.glow-purple { background: #b06fff; }
.glow-rose   { background: #ff7ea6; }

/* Card content */
.card-icon {
  font-size: 44px;
  color: rgba(255, 255, 255, 0.9);
  line-height: 1;
}

.card-title {
  font-size: 18px;
  font-weight: 600;
  color: #fff;
  letter-spacing: 0.02em;
}

.card-org {
  font-size: 11px;
  font-weight: 500;
  letter-spacing: 0.12em;
  text-transform: uppercase;
  color: rgba(255, 255, 255, 0.38);
}

.card-description {
  font-size: 13px;
  color: rgba(255, 255, 255, 0.55);
  text-align: center;
}

.card-arrow {
  font-size: 18px;
  color: rgba(255, 255, 255, 0.5);
  opacity: 0;
  transition: opacity 0.3s, transform 0.3s;
  margin-top: 4px;
}

/* ── Responsive ─────────────────────────── */
@media (max-width: 768px) {
  .home-cards {
    flex-direction: column;
    max-width: 400px;
  }

  .glass-card {
    padding: 28px 24px;
    flex-direction: row;
    gap: 16px;
    justify-content: flex-start;
    align-items: center;
  }

  .card-glow {
    display: none;
  }

  .card-arrow {
    margin-left: auto;
    opacity: 1;
    transform: none;
  }
}
</style>
