function clamscan-full-home
    sudo mkdir -p /tmp/quarantine
    and sudo clamscan -r -i --move=/tmp/quarantine ~
end
