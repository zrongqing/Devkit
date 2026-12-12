<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { Refresh } from '@element-plus/icons-vue'
import { loadPermissions, permissions, session } from '../api/session'
import { backendServices, checkService, initializationSteps, initializeSystemData, type Readiness } from '../api/systemInitialization'
import { useNavigationStore } from '../stores/navigation'

const router = useRouter()
const navigation = useNavigationStore()
const checking = ref(false)
const initializing = ref(false)
const checkedAt = ref('')
const serviceStates = ref<Partial<Record<typeof backendServices[number]['id'], Readiness>>>({})
const results = ref<{ label: string; error?: string }[]>([])
const preflightFailed = ref(false)
const canInitialize = computed(() => permissions.value?.administrator === true)
const allReady = computed(() => backendServices.every(service => serviceStates.value[service.id] === 'ready'))
const statusText = { ready: '已就绪', 'not-ready': '运行中，未就绪', unreachable: '无法验证' }
const statusType = { ready: 'success', 'not-ready': 'warning', unreachable: 'danger' } as const

async function refresh() {
  checking.value = true
  preflightFailed.value = false
  serviceStates.value = {}
  try {
    await Promise.all(backendServices.map(async (service) => {
      serviceStates.value[service.id] = await checkService(service.path)
    }))
    checkedAt.value = new Date().toLocaleTimeString('zh-CN')
  } finally {
    checking.value = false
  }
}

async function initialize() {
  if (!canInitialize.value || checking.value || initializing.value) return
  initializing.value = true
  results.value = []
  try {
    await refresh()
    if (!allReady.value) {
      preflightFailed.value = true
      return
    }
    const completed = await Promise.allSettled(initializationSteps.map(step => initializeSystemData(step.path)))
    results.value = completed.map((result, index) => ({
      label: initializationSteps[index]!.label,
      error: result.status === 'rejected'
        ? (result.reason instanceof Error ? result.reason.message : '初始化失败，请重试。')
        : undefined,
    }))
    if (completed[0]?.status === 'fulfilled') void navigation.load(true)
  } finally {
    initializing.value = false
  }
}

onMounted(() => {
  void refresh()
  if (session.value) void loadPermissions(true).catch(() => undefined)
})
</script>

<template>
  <main class="welcome-page">
    <section class="welcome-panel setup-panel" aria-labelledby="setup-title">
      <header class="setup-heading">
        <h1 id="setup-title">服务检查</h1>
        <el-button :icon="Refresh" :loading="checking" :disabled="initializing" @click="refresh">重新检查</el-button>
      </header>
      <ul class="setup-services" aria-label="后端服务状态" aria-live="polite">
        <li v-for="service in backendServices" :key="service.id">
          <span>{{ service.label }}</span>
          <el-tag v-if="serviceStates[service.id]" :type="statusType[serviceStates[service.id]!]">
            {{ statusText[serviceStates[service.id]!] }}
          </el-tag>
          <el-tag v-else type="info">检查中</el-tag>
        </li>
      </ul>
      <p v-if="checkedAt && !checking" class="setup-note">上次检查 {{ checkedAt }}</p>

      <section class="setup-initialization" aria-labelledby="initialization-title">
        <h2 id="initialization-title">系统初始化</h2>
        <p class="setup-note">补齐缺失的内置角色、默认菜单、系统设置和默认文件存储。</p>
        <el-button v-if="canInitialize" type="primary" :loading="initializing" :disabled="checking || !allReady" @click="initialize">
          初始化系统
        </el-button>
        <el-button v-else-if="!session" type="primary" @click="router.push({ name: 'login', query: { redirect: '/setup' } })">
          以管理员身份登录
        </el-button>
        <p v-else class="setup-note">仅管理员可初始化系统。</p>
        <el-alert v-if="preflightFailed" class="setup-feedback" type="warning" :closable="false" title="服务尚未全部就绪，请检查服务状态后重试。" />
        <div v-if="results.length" class="setup-feedback" aria-live="polite">
          <el-alert v-for="result in results" :key="result.label" :type="result.error ? 'error' : 'success'"
            :title="`${result.label} ${result.error ? '初始化失败' : '已就绪'}`" :description="result.error" :closable="false" />
        </div>
      </section>
      <el-button class="setup-back" link @click="router.push('/')">返回首页</el-button>
    </section>
  </main>
</template>

<style scoped>
.setup-panel { padding: clamp(20px, 5vw, 40px); text-align: left; }
.setup-heading { display: flex; align-items: center; justify-content: space-between; gap: 16px; }
.setup-heading h1 { font-size: clamp(24px, 5vw, 34px); letter-spacing: normal; }
.setup-services { list-style: none; margin: 24px 0 0; padding: 0; border: 1px solid #ffffff30; border-radius: 12px; }
.setup-services li { display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 14px 16px; }
.setup-services li + li { border-top: 1px solid #ffffff24; }
.setup-note { color: #cbd5ee; margin: 10px 0 16px; font-size: 14px; line-height: 1.5; }
.setup-initialization { border-top: 1px solid #ffffff30; padding-top: 20px; margin-top: 24px; }
.setup-initialization h2 { margin: 0; font-size: 18px; }
.setup-feedback { display: grid; gap: 8px; margin-top: 16px; }
.setup-back { margin-top: 20px; color: #cbd5ee; }
</style>
