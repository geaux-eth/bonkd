set -e
S=/home/claude/work/sfx/src; O=/home/claude/bonkd/art/holiday/sfx
enc(){ ffmpeg -y -loglevel error "$@" -ac 1 -ar 44100 -b:a 96k; }
# tree hit: a short jingle from the sleigh-bell chime + the small thud underneath
enc -ss 0.30 -t 1.1 -i $S/7110c86a*.mp3 -ss 0.05 -t 0.9 -i $S/8ee94590*.mp3 -filter_complex "[0]afade=t=out:st=0.7:d=0.4,volume=2.2[a];[1]afade=t=out:st=0.5:d=0.4,volume=0.55[b];[a][b]amix=inputs=2:normalize=0,alimiter=limit=0.8" $O/treeHit.mp3
# pickup: a softer, shorter jingle
enc -ss 0.30 -t 0.8 -i $S/7110c86a*.mp3 -af "afade=t=out:st=0.45:d=0.35,volume=1.6" $O/treeGet.mp3
# cannon fire (tree launcher + Barn-zooka)
enc -i $S/37cc81ae*.mp3 -af "afade=t=out:st=1.3:d=0.6,volume=0.9" $O/cannonShot.mp3
# reload (any weapon that reloads), turned down
enc -i $S/2ad37449*.mp3 -af "volume=0.45" $O/gunLoad.mp3
# Milk & Cookies
enc -ss 0.45 -t 1.0 -i $S/4f461a94*.mp3 -af "afade=t=out:st=0.65:d=0.35,volume=1.4" $O/plateDrop.mp3
enc -i $S/cf7dbe44*.mp3 -af "volume=0.4,afade=t=in:d=0.6,afade=t=out:st=4.8:d=1.2" $O/sleighPass.mp3
enc -ss 2 -t 7 -i $S/199a6f4f*.mp3 -af "afade=t=in:d=0.8,afade=t=out:st=5.5:d=1.5,volume=0.7" $O/blizzard.mp3
enc -ss 0.2 -t 2.4 -i $S/18de4173*.mp3 -af "afade=t=in:d=0.15,afade=t=out:st=1.8:d=0.6,volume=0.8" $O/gallop.mp3
enc -ss 0.15 -t 0.85 -i $S/ed3fde71*.mp3 -af "afade=t=out:st=0.6:d=0.25,volume=1.8" $O/snort.mp3
enc -ss 0.05 -t 1.1 -i $S/8ee94590*.mp3 -af "afade=t=out:st=0.7:d=0.4,volume=0.8" $O/thudS.mp3
enc -i $S/586c5dba*.mp3 -af "volume=0.7" $O/thudB.mp3
# super cue: 9.4 s (user, Dec 19: longer super) from the hit right after the break at 14.82 s
enc -ss 14.82 -t 9.4 -i $S/a2b4a63a*.mp3 -af "afade=t=out:st=8.2:d=1.2,volume=0.85" $O/cue_milk.mp3
