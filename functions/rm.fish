function rm
    if test (id -u) = 0
        echo "sudo no worky with this function - run as normal user or prepend with /bin/"
        return 1
    else
        set command /bin/rm
    end

    if test (which fd) >/dev/null 2>&1
        set fd (which fd)
    else
        set fd /bin/fdfind
    end

    argparse -u -- $argv

    if test -z "$argv"
        elog "You moron. You supplied no args. Literally what was the point?"
        return 1
    end

    function delete
        set command $argv[1]
        set -e argv[1]
        argparse -u -- $argv
        asktry $command $argv_opts --one-file-system -- $argv
        return $status
    end

    for f in $argv
        # Test if its not a file
        if not test -f "$f"
            set -a folders "$f"
        end
        if not test -e "$f"
            elog "$f doesn't exist"
            return 1
        end
        # Test if files/directories can be deleted
        if not test -w (dirname -- "$f")
            set -a bad_files "$f"
        end
    end
    if not test -z "$bad_files"
        ask "You don't have permission to delete these files: $bad_files. Use sudo?" || return 1
        set command 'sudo rm'
    end
    test "$argv_opts" = "" || set -a command "$argv_opts"
    if ! set -q folders
        delete "$command" -- $argv
        return $status
    end

    for f in $folders
        # Check if the argument is a mount point using findmnt
        if test -z $f # If array element is empty
            continue
        end
        set total_files (math $total_files + ($fd -H . "$f" | wc -l))
        set mounts (cut -d' ' -f2 /proc/mounts | grep -P "^\Q$f\E")
        if test $status -eq 0
            wlog "Folder contains the following mounts: "
            findmnt / | head -1
            for line in $mounts
                findmnt -n $line
            end
        end
    end
    set count (math $total_files + (math (count $argv) - (count $folders)))
    echo
    wlog "About to delete $count file(s)!"
    delete "$command" -- $argv
end
