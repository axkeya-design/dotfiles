function clamscan-full
    sudo mkdir -p /tmp/quarantine
    and sudo clamscan -r -i --exclude-dir="^/sys" --exclude-dir="^/proc" --exclude-dir="^/dev" --move=/tmp/quarantine /
end
