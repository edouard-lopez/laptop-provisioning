# Load the functions from the checkout, so editing one takes effect in the next shell.
# First in the path: copies made earlier by the dotfiles install.sh are ignored.
set --global --prepend fish_function_path $HOME/dotfiles/includes/fish/functions
