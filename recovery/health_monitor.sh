#!/usr/bin/env bash

PROJECT_DIR="$HOME/self-healing-platform"
ANSIBLE_DIR="$PROJECT_DIR/ansible"
LOG_DIR="$PROJECT_DIR/recovery/logs"
LOG_FILE="$LOG_DIR/health-monitor.log"

mkdir -p "$LOG_DIR"

cd "$ANSIBLE_DIR" || exit 1

{
    echo "========================================"
    echo "Health check started: $(date)"

    flock -n /tmp/self-healing-monitor.lock \
ansible-playbook \
    -i inventories/aws_ec2.yml \
    playbooks/check_and_recover.yml

    RESULT=$?

    echo "Health check finished: $(date)"
    echo "Ansible exit code: $RESULT"
} >> "$LOG_FILE" 2>&1

exit "$RESULT"
