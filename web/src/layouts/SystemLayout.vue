<script setup lang="ts">
import { computed, nextTick, onMounted, ref, shallowRef, watch } from "vue";
import { ElMessage, type DropdownInstance, type MenuInstance } from "element-plus";
import {
  ArrowLeft,
  CopyDocument,
  Fold,
  Expand,
  Hide,
  Grid,
  Lock,
  Menu as MenuIcon,
  Refresh,
} from "@element-plus/icons-vue";
import { useRoute, useRouter } from "vue-router";
import RecursiveMenuItem from "../components/navigation/RecursiveMenuItem.vue";
import PageAccessView from "../components/PageAccessView.vue";
import { useNavigationStore } from "../stores/navigation";
import { canCloseTab, useTabsStore } from "../stores/tabs";
import { session, saveSession, loadPermissions, permissionDenied } from "../api/session";
import { logout } from "../api/auth";
import type { NavigationMenuNode } from "../types/navigation";

const route = useRoute();
const router = useRouter();
const navigation = useNavigationStore();
const tabs = useTabsStore();
type NavigationMode = "expanded" | "icons" | "hidden";
function restoreNavigation(): NavigationMode {
  try { const value = localStorage.getItem("devkit.navigation-mode"); return value === "icons" || value === "hidden" ? value : "expanded"; }
  catch { return "expanded"; }
}
const navigationMode = ref<NavigationMode>(restoreNavigation());
const collapsed = computed(() => navigationMode.value === "icons" && !mobileMenuOpen.value);
function setNavigationMode(mode: NavigationMode) {
  navigationMode.value = mode;
  mobileMenuOpen.value = false;
  try { localStorage.setItem("devkit.navigation-mode", mode); } catch { /* Storage can be unavailable. */ }
}
const mobileMenuOpen = ref(false);
const initialized = ref(false);
const refreshingPermissions = ref(false);
const tabMenu = ref<DropdownInstance>();
const tabMenuTarget = ref("");
const tabMenuAnchor = shallowRef<{ getBoundingClientRect: () => DOMRect }>();
const contextTab = computed(() => tabs.find(tabMenuTarget.value));
const activeTitle = computed(() => tabs.find(tabs.activeId)?.title ?? "首页");

const directoryStorageKey = "devkit.navigation-closed-directories";
const menu = ref<MenuInstance>();
const closedDirectories = ref(restoreClosedDirectories());
const directoryIds = computed(() => collectDirectoryIds(navigation.nodes));
const openedDirectories = computed(() => directoryIds.value.filter((id) => !closedDirectories.value.has(id)));
let restoringDirectories = false;

function restoreClosedDirectories(): Set<string> {
  try {
    const value: unknown = JSON.parse(localStorage.getItem(directoryStorageKey) ?? "null");
    if (Array.isArray(value) && value.every((id): id is string => typeof id === "string")) return new Set(value);
  } catch { /* Storage can be unavailable or invalid. */ }
  return new Set();
}

function collectDirectoryIds(nodes: NavigationMenuNode[]): string[] {
  return nodes.flatMap((node) => node.type === "directory" ? [node.id, ...collectDirectoryIds(node.children)] : []);
}

function saveDirectoryState(id: string, open: boolean) {
  if (collapsed.value || restoringDirectories) return;
  const changed = open ? closedDirectories.value.delete(id) : !closedDirectories.value.has(id);
  if (!changed) return;
  if (!open) closedDirectories.value.add(id);
  try {
    localStorage.setItem(directoryStorageKey, JSON.stringify([...closedDirectories.value]));
  } catch { /* Keep the current state even if storage is unavailable. */ }
}

watch([directoryIds, collapsed], async ([ids, isCollapsed], _, onCleanup) => {
  let stale = false;
  onCleanup(() => { stale = true; });
  restoringDirectories = true;
  // Wait for Element Plus to register the submenus and apply its active item.
  await nextTick();
  if (stale) return;
  if (!isCollapsed && menu.value) {
    for (const id of openedDirectories.value) menu.value.open(id);
    // Opening a child also opens its ancestors. Restore closed parents last.
    for (const id of ids) if (closedDirectories.value.has(id)) menu.value.close(id);
  }
  restoringDirectories = false;
}, { immediate: true });

onMounted(async () => {
  tabs.reset();
  if (session.value) {
    try {
      await loadPermissions();
    } catch {
      saveSession(null);
    }
  }
  await navigation.load();
  const home = navigation.findByRouteKey("home");
  if (home) {
    tabs.open(home);
  }
  syncRoute(String(route.params.routeKey ?? "home"));
  initialized.value = true;
});

async function signOut() {
  const token = session.value?.refreshToken;
  saveSession(null);
  tabs.reset();
  await navigation.load(true);
  if (token) {
    try {
      await logout(token);
    } catch {
      /* Local session is already removed. */
    }
  }
  await router.replace("/login");
}

async function refreshPermissionCache() {
  if (!session.value || refreshingPermissions.value) return;
  refreshingPermissions.value = true;
  try {
    await loadPermissions(true);
    await navigation.load(true);
    const current = String(route.params.routeKey ?? "home");
    if (current !== "home" && !navigation.findByRouteKey(current)) await router.replace("/system/home");
    ElMessage.success("权限已更新");
  } catch (error) {
    ElMessage.error(error instanceof Error ? error.message : "刷新权限失败，请稍后重试");
  } finally {
    refreshingPermissions.value = false;
  }
}

watch(
  () => route.params.routeKey,
  (routeKey) => {
    if (initialized.value) {
      syncRoute(String(routeKey ?? "home"));
    }
  },
);

watch(
  () => navigation.items,
  () => {
    if (!initialized.value) return;
    const unavailable: string[] = [];
    for (const tab of tabs.tabs) {
      const menu = navigation.findByRouteKey(tab.routeKey);
      if (menu) {
        tab.title = menu.title;
        tab.isClosable = tab.routeKey !== "home" && menu.isClosable;
      } else if (tab.routeKey !== "home") {
        unavailable.push(tab.id);
      }
    }
    if (unavailable.length) tabs.remove(unavailable);
    const active = tabs.find(tabs.activeId);
    if (active && !navigation.findByRouteKey(String(route.params.routeKey ?? "home")))
      navigateTo(active.routeKey, true);
  },
);
watch(
  () => session.value?.user.id,
  (id) => {
    if (!id) tabs.reset();
  },
);

function syncRoute(routeKey: string) {
  const menu = navigation.findByRouteKey(routeKey);
  if (menu) {
    tabs.open(menu);
  } else if (routeKey === "home") {
    tabs.open({
      id: "home",
      menuCode: "home",
      type: "module",
      parentId: null,
      title: "首页",
      routeKey: "home",
      iconKey: "home",
      order: 0,
      isClosable: false,
    });
  } else {
    tabs.openUnavailable(routeKey);
  }
}

function selectMenu(id: string) {
  const menu = navigation.findById(id);
  if (!menu?.routeKey) return;
  mobileMenuOpen.value = false;
  navigateTo(menu.routeKey);
}

function changeTab(name: string | number) {
  const tab = tabs.find(String(name));
  if (!tab) return;
  tabs.activate(tab.id);
  navigateTo(tab.routeKey);
}

function removeTab(name: string | number) {
  tabs.close(String(name));
  syncActiveTabRoute();
}

function syncActiveTabRoute() {
  const active = tabs.find(tabs.activeId);
  if (active) navigateTo(active.routeKey, true);
}

async function openTabMenu(event: MouseEvent | KeyboardEvent) {
  if (event instanceof KeyboardEvent && event.key !== "ContextMenu" && !(event.shiftKey && event.key === "F10")) return;
  const item = event.target instanceof Element ? event.target.closest<HTMLElement>('[role="tab"]') : null;
  if (!item || item.closest(".el-tabs") !== event.currentTarget) return;

  const id = item.querySelector<HTMLElement>("[data-workspace-tab]")?.dataset.workspaceTab;
  if (!id || !tabs.find(id)) return;

  event.preventDefault();
  tabMenuTarget.value = id;
  const point = event instanceof MouseEvent && (event.clientX || event.clientY)
    ? new DOMRect(event.clientX, event.clientY, 0, 0)
    : item.getBoundingClientRect();
  tabMenuAnchor.value = { getBoundingClientRect: () => point };
  await nextTick();
  tabMenu.value?.handleOpen();
}

async function runTabCommand(command: "lock" | "close" | "left" | "right" | "copyCode") {
  const tab = contextTab.value;
  if (!tab) return;
  if (command === "copyCode") {
    try {
      await navigator.clipboard.writeText(tab.menuCode);
      ElMessage.success("已复制页面编码");
    } catch {
      ElMessage.warning("无法复制页面编码");
    }
  } else if (command === "lock") tabs.toggleLock(tab.id);
  else if (command === "close") removeTab(tab.id);
  else {
    tabs.closeSide(tab.id, command);
    syncActiveTabRoute();
  }
}

async function retryMenus() {
  if (session.value) await loadPermissions(true);
  await navigation.load(true);
  syncRoute(String(route.params.routeKey ?? "home"));
}

function navigateTo(routeKey: string, replace = false) {
  const path = `/system/${encodeURIComponent(routeKey)}`;
  if (route.path === path) return;
  void (replace ? router.replace(path) : router.push(path));
}
</script>

<template>
  <div class="system-shell">
    <aside
      class="system-sidebar"
      :class="{ 'is-collapsed': collapsed, 'is-hidden': navigationMode === 'hidden' && !mobileMenuOpen, 'is-mobile-open': mobileMenuOpen }"
    >
      <div class="sidebar-brand">
        <span class="brand-icon"
          ><el-icon><Grid /></el-icon
        ></span>
        <div v-show="!collapsed">
          <strong>Devkit</strong><small>Workspace</small>
        </div>
      </div>

      <el-scrollbar class="sidebar-scroll">
        <el-menu
          ref="menu"
          :default-active="tabs.activeId"
          :default-openeds="openedDirectories"
          :collapse="collapsed"
          :collapse-transition="false"
          class="navigation-menu"
          @open="saveDirectoryState($event, true)"
          @close="saveDirectoryState($event, false)"
          @select="selectMenu"
        >
          <RecursiveMenuItem
            v-for="item in navigation.nodes"
            :key="item.id"
            :item="item"
          />
        </el-menu>
        <div v-if="navigation.loading && !navigation.loaded" class="menu-state">
          <el-skeleton :rows="3" animated />
        </div>
        <div v-else-if="navigation.error" class="menu-error">
          <p>{{ navigation.error }}</p>
          <el-button text type="primary" :icon="Refresh" @click="retryMenus"
            >重新加载</el-button
          >
        </div>
      </el-scrollbar>

      <div class="sidebar-controls" role="group" aria-label="导航显示方式">
        <button
          type="button"
          class="sidebar-control"
          title="展开导航"
          aria-label="展开导航"
          :aria-pressed="navigationMode === 'expanded'"
          :disabled="navigationMode === 'expanded'"
          @click="setNavigationMode('expanded')"
        >
          <el-icon><Expand /></el-icon><span v-show="!collapsed">展开</span>
        </button>
        <button
          type="button"
          class="sidebar-control"
          title="收起为图标"
          aria-label="收起为图标"
          :aria-pressed="navigationMode === 'icons'"
          :disabled="navigationMode === 'icons'"
          @click="setNavigationMode('icons')"
        >
          <el-icon><Fold /></el-icon><span v-show="!collapsed">图标</span>
        </button>
        <button
          type="button"
          class="sidebar-control"
          title="完全隐藏"
          aria-label="完全隐藏"
          @click="setNavigationMode('hidden')"
        >
          <el-icon><Hide /></el-icon><span v-show="!collapsed">隐藏</span>
        </button>
      </div>
    </aside>

    <button
      v-if="mobileMenuOpen"
      class="sidebar-backdrop"
      aria-label="关闭导航"
      @click="mobileMenuOpen = false"
    />

    <button v-if="navigationMode === 'hidden'" type="button" class="sidebar-restore" aria-label="展开导航" title="展开导航" @click="setNavigationMode('expanded')">
      <el-icon><Expand /></el-icon>
    </button>
    <section class="system-main">
      <header class="system-header">
        <div class="header-left">
          <el-button
            class="mobile-menu-button"
            circle
            aria-label="展开导航"
            :icon="MenuIcon"
            @click="mobileMenuOpen = true"
          />
          <div>
            <strong :title="activeTitle">{{ activeTitle }}</strong><span>模块化业务开发框架</span>
          </div>
        </div>
        <div class="header-actions">
          <span v-if="session" class="session-username" style="margin-right: 12px">{{
            session.user.userName
          }}</span
          ><el-button v-if="session" :icon="Refresh" :loading="refreshingPermissions" title="刷新权限" @click="refreshPermissionCache"
            ><span class="refresh-permission-label">刷新权限</span></el-button
          ><el-button v-if="session" @click="signOut">退出登录</el-button
          ><el-button v-else type="primary" @click="router.push('/login')"
            >登录</el-button
          ><el-button :icon="ArrowLeft" @click="router.push('/')"
            >返回欢迎页</el-button
          >
        </div>
      </header>

      <div v-if="session && permissionDenied" class="permission-warning">
        <span>服务端拒绝了该操作，当前权限可能已变化。请刷新权限或重新登录。</span>
        <el-button size="small" :loading="refreshingPermissions" @click="refreshPermissionCache">刷新权限</el-button>
        <el-button size="small" @click="signOut">重新登录</el-button>
      </div>

      <el-tabs
        :model-value="tabs.activeId"
        type="card"
        class="workspace-tabs"
        @tab-change="changeTab"
        @tab-remove="removeTab"
        @contextmenu="openTabMenu"
        @keydown="openTabMenu"
      >
        <el-tab-pane
          v-for="tab in tabs.tabs"
          :key="tab.id"
          :name="tab.id"
          :label="tab.title"
          :closable="canCloseTab(tab)"
          lazy
        >
          <template #label>
            <span class="workspace-tab-label" :data-workspace-tab="tab.id">
              <el-icon v-if="tab.locked" title="已锁定" aria-label="已锁定"><Lock /></el-icon>
              {{ tab.title }}
            </span>
          </template>
          <PageAccessView
            :route-key="tab.routeKey"
          />
        </el-tab-pane>
      </el-tabs>
      <el-dropdown
        ref="tabMenu"
        virtual-triggering
        :virtual-ref="tabMenuAnchor"
        trigger="contextmenu"
        placement="bottom-start"
        :show-arrow="false"
        @command="runTabCommand"
      >
        <template #dropdown>
          <el-dropdown-menu v-if="contextTab">
            <el-dropdown-item command="lock" :disabled="contextTab.routeKey === 'home'">
              {{ contextTab.locked ? '解锁标签' : '锁定标签' }}
            </el-dropdown-item>
            <el-dropdown-item command="close" :disabled="!canCloseTab(contextTab)" divided>关闭当前标签</el-dropdown-item>
            <el-dropdown-item command="left" :disabled="!tabs.tabsOnSide(contextTab.id, 'left').length">关闭左边标签</el-dropdown-item>
            <el-dropdown-item command="right" :disabled="!tabs.tabsOnSide(contextTab.id, 'right').length">关闭右边标签</el-dropdown-item>
            <el-dropdown-item command="copyCode" :icon="CopyDocument" divided title="复制页面编码">
              <small class="workspace-tab-code">页面编码 <code>{{ contextTab.menuCode }}</code></small>
            </el-dropdown-item>
          </el-dropdown-menu>
        </template>
      </el-dropdown>
    </section>
  </div>
</template>

<style scoped>
.workspace-tab-code {
  max-width: min(360px, 65vw);
  font-size: 12px;
  white-space: normal;
  overflow-wrap: anywhere;
}
</style>
