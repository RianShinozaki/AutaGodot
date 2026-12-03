extends Sprite2D


func attach_to_chain(chain_link: ChainLink):
	get_parent().attach_to_chain(chain_link)
