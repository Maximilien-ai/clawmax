import fs from 'fs'
import path from 'path'
import { getWorkspacePath } from './workspace'
import { readDashboardChatConversations, workspaceDashboardSessionPrefix } from './dashboard-chat-conversations'

/** Read only bounded runtime session metadata, never guess ownership from agent name or age. */
export function legacyChatFileBelongsToWorkspace(file: string, agentId: string): boolean {
  let fd: number | undefined
  try {
    fd = fs.openSync(file, 'r')
    const buffer = Buffer.alloc(64 * 1024)
    const bytes = fs.readSync(fd, buffer, 0, buffer.length, 0)
    const end = buffer.indexOf(10, 0)
    if (end < 0 || end >= bytes) return false
    const header = JSON.parse(buffer.subarray(0, end).toString('utf8'))
    if (header.type !== 'session' || typeof header.cwd !== 'string') return false
    const cwd = fs.realpathSync(header.cwd)
    const workspace = fs.realpathSync(getWorkspacePath())
    return cwd === workspace || cwd === fs.realpathSync(path.join(workspace, 'AGENTS', agentId))
  } catch { return false }
  finally { if (fd !== undefined) fs.closeSync(fd) }
}

export function workspaceOwnsChatArchive(agentId: string, archiveDir: string, filename: string): boolean {
  if (path.basename(filename) !== filename || filename.includes('..') || /[\\\r\n]/.test(filename)) return false
  if (filename.startsWith(workspaceDashboardSessionPrefix())) return true
  const conversations = readDashboardChatConversations(agentId)
  const owned = [conversations.activeSessionId, ...conversations.ended.map(entry => entry.sessionId)].filter((id): id is string => !!id)
  if (owned.some(id => filename.startsWith(`${id}_`))) return true
  return legacyChatFileBelongsToWorkspace(path.join(archiveDir, filename), agentId)
}
