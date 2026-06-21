import type { SandboxRole } from '@/types'

export interface RoleMeta {
  label: string
  description: string
  tools: string[]
  badgeClass: string
}

export const ROLE_METADATA: Record<SandboxRole, RoleMeta> = {
  ba: {
    label: 'Business Analyst',
    description: 'Documentation, analysis, and stakeholder reporting tools.',
    tools: ['Web browser', 'Markdown editor', 'LibreOffice Calc / Writer', 'Draw.io', 'Claude CLI'],
    badgeClass: 'bg-blue-500/15 text-blue-400',
  },
  frontend_dev: {
    label: 'Frontend Developer',
    description: 'UI development with Node.js, modern frameworks, component tooling, and live browser preview.',
    tools: ['Node.js 20', 'npm / yarn / pnpm', 'React / Vue / Svelte', 'Next.js', 'Tailwind CSS', 'Vite', 'Storybook', 'ESLint / Prettier', 'Browser preview', 'Claude CLI'],
    badgeClass: 'bg-accent/15 text-accent',
  },
  backend_dev: {
    label: 'Backend Developer',
    description: 'Server-side development with Python, REST APIs, relational databases, caching, and container tools.',
    tools: ['Python 3.12', 'FastAPI / Django', 'uv / pip', 'PostgreSQL client (psql)', 'Redis CLI', 'Alembic', 'httpie / curl', 'Docker CLI', 'Claude CLI'],
    badgeClass: 'bg-purple-500/15 text-purple-400',
  },
  tester: {
    label: 'QA Tester',
    description: 'End-to-end, unit, API, and load testing with modern test runners.',
    tools: ['Playwright', 'Cypress', 'Jest / Vitest', 'k6', 'Postman CLI (newman)', 'Chromium headless', 'Claude CLI'],
    badgeClass: 'bg-ok/15 text-ok',
  },
  devops: {
    label: 'DevOps Engineer',
    description: 'Infrastructure provisioning, container orchestration, and CI/CD tooling.',
    tools: ['Docker + Docker Compose', 'kubectl / Helm', 'Terraform', 'AWS CLI', 'Ansible', 'GitHub Actions runner', 'Claude CLI'],
    badgeClass: 'bg-warn/15 text-warn',
  },
}
