<template>
  <div class="shader-bg">
    <div class="blob blob-1" />
    <div class="blob blob-2" />
    <div class="blob blob-3" />
    <div class="blob blob-4" />
  </div>
</template>

<style scoped>
.shader-bg {
  position: fixed;
  inset: 0;
  z-index: 0;
  background: #06061a;
  overflow: hidden;
}

.blob {
  position: absolute;
  border-radius: 50%;
  filter: blur(90px);
  will-change: transform;
}

.blob-1 {
  width: 700px;
  height: 700px;
  background: radial-gradient(circle, rgba(72, 28, 180, 0.75) 0%, transparent 70%);
  top: -200px;
  left: -150px;
  animation: drift1 20s ease-in-out infinite alternate;
}

.blob-2 {
  width: 600px;
  height: 600px;
  background: radial-gradient(circle, rgba(140, 30, 100, 0.65) 0%, transparent 70%);
  bottom: -150px;
  right: -100px;
  animation: drift2 25s ease-in-out infinite alternate;
}

.blob-3 {
  width: 500px;
  height: 500px;
  background: radial-gradient(circle, rgba(30, 60, 160, 0.6) 0%, transparent 70%);
  top: 35%;
  left: 25%;
  animation: drift3 18s ease-in-out infinite alternate;
}

.blob-4 {
  width: 400px;
  height: 400px;
  background: radial-gradient(circle, rgba(100, 20, 130, 0.55) 0%, transparent 70%);
  top: 10%;
  right: 15%;
  animation: drift1 22s ease-in-out infinite alternate-reverse;
}

@keyframes drift1 {
  0%   { transform: translate(0,    0)    scale(1);    }
  40%  { transform: translate(80px, -60px) scale(1.12); }
  100% { transform: translate(40px, 80px) scale(0.95); }
}

@keyframes drift2 {
  0%   { transform: translate(0,    0)    scale(1);    }
  35%  { transform: translate(-70px, 50px) scale(1.08); }
  100% { transform: translate(60px, -80px) scale(1.15); }
}

@keyframes drift3 {
  0%   { transform: translate(0,    0)    scale(1);    }
  50%  { transform: translate(-50px, -70px) scale(1.1); }
  100% { transform: translate(90px,  40px) scale(0.9); }
}
</style>
