# Tools that home/ installs on x1 and t490, read without Nix.
source (status dirname)/lib/helpers.fish

function file_has --description "Print yes when the file contains the text, or no" --argument-names file text
    test -e $file; and matches $text <$file; or echo no
end

# Terminal tools
@test "x1 and t490 get the terminal tools" "$(file_has home/common.nix ./terminal-tools.nix)" = yes
for tool in asdf-vm atuin packages/icons-in-terminal.nix
    @test "the terminal tools include $tool" "$(file_has home/terminal-tools.nix $tool)" = yes
end
@test "config.fish finds the icon names" "$(file_has home/terminal-tools.nix '"icons-in-terminal"')" = yes
# config.fish, .bashrc and .zshrc source it as soon as atuin is installed.
for shell in fish bash
    @test "$shell can source ~/.atuin/bin/env" "$($shell -c '. home/atuin/env && echo yes' 2>/dev/null; or echo no)" = yes
end

# Papirus
set papirus home/papirus.nix
@test "x1 and t490 get Papirus" "$(file_has home/common.nix ./papirus.nix)" = yes
@test "the folder color can be changed" "$(file_has $papirus 'options.laptop.folderColor')" = yes
for desktop in cinnamon gnome
    @test "$desktop uses Papirus" "$(file_has $papirus "\"org/$desktop/desktop/interface\"")" = yes
end
