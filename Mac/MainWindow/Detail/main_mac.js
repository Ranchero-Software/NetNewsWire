function scrollDetection() {
	window.onscroll = function(event) {
		window.webkit.messageHandlers.windowDidScroll.postMessage(window.scrollY);
	}
}

function linkHover() {
	window.onmouseover = function(event) {
		var closestAnchor = event.target.closest('a')
		if (closestAnchor) {
			window.webkit.messageHandlers.mouseDidEnter.postMessage(closestAnchor.href);
		}
	}
	window.onmouseout = function(event) {
		var closestAnchor = event.target.closest('a')
		if (closestAnchor) {
			window.webkit.messageHandlers.mouseDidExit.postMessage(closestAnchor.href);
		}
	}
}

// A tooltip next to the hovered link, showing its URL, for themes with showLinkTooltips in their Info.plist.
const linkTooltip = {
	showDelay: 250,
	// Moving to another link this soon after the tooltip hides shows it without the delay.
	skipDelayInterval: 400,
	// Room for the hand pointer, which hangs down from the link.
	gapBelow: 8,
	gapAbove: 3,
	edgeInset: 10,
	maximumWidth: 480,
	// Images up to this height, such as emoji and icons, are part of a line of text.
	maximumInlineImageHeight: 40,

	element: null,
	link: null,
	isShowing: false,
	// The last link clicked. Its tooltip stays hidden until the pointer leaves it.
	clickedLink: null,
	showTimer: null,
	lastHideTime: -Infinity,

	install() {
		this.element = document.createElement("span");
		this.element.className = "nnw-link-tooltip";
		this.element.dir = "ltr";
		this.element.setAttribute("aria-hidden", "true");
		document.body.appendChild(this.element);

		document.addEventListener("mouseover", event => this.mouseDidMove(event));
		document.addEventListener("mousemove", event => this.mouseDidMove(event));
		document.addEventListener("mouseout", event => {
			if (!event.relatedTarget) {
				this.hide();
			}
		});
		document.addEventListener("mousedown", event => {
			this.hide();
			this.clickedLink = this.linkForTooltip(event.target);
		});
		// Capturing, since scroll events in overflow containers don’t bubble.
		document.addEventListener("scroll", () => {
			this.hide();
			// Otherwise the tooltip would flash as links scroll under the pointer.
			this.lastHideTime = -Infinity;
		}, true);
		window.addEventListener("resize", () => this.hide());
	},

	mouseDidMove(event) {
		const link = this.linkForTooltip(event.target);
		if (link !== this.clickedLink) {
			this.clickedLink = null;
		}
		if (link !== this.link) {
			this.hide();
			if (link && link !== this.clickedLink && event.buttons === 0) {
				this.scheduleShow(link);
			}
		}
	},

	linkForTooltip(target) {
		const link = target.closest("a[href]");
		// A footnote opens a popover.
		if (!link || !link.href || link.matches(".footnote")) {
			return null;
		}
		return link;
	},

	scheduleShow(link) {
		this.link = link;
		if (performance.now() - this.lastHideTime < this.skipDelayInterval) {
			this.show();
		} else {
			this.showTimer = setTimeout(() => this.show(), this.showDelay);
		}
	},

	show() {
		this.setURL(this.link.href);
		this.position();
		this.element.classList.add("visible");
		this.isShowing = true;
	},

	hide() {
		clearTimeout(this.showTimer);
		if (this.isShowing) {
			this.lastHideTime = performance.now();
		}
		this.link = null;
		this.isShowing = false;
		this.element.classList.remove("visible");
	},

	// The domain, then the rest, truncated in the middle to fit.
	setURL(href) {
		const url = href.replace(/^https?:\/\//i, "").replace(/^([^\/?#]+)\/$/, "$1");
		const hostLength = url.search(/[\/?#]/);
		const host = document.createElement("span");
		host.className = "nnw-link-tooltip-host";
		host.textContent = hostLength < 0 ? url : url.slice(0, hostLength);
		const path = hostLength < 0 ? "" : url.slice(hostLength);
		const pathNode = document.createTextNode(path);
		this.element.replaceChildren(host, pathNode);

		const maximumWidth = Math.min(this.maximumWidth, document.documentElement.clientWidth - this.edgeInset * 2);
		this.element.style.maxWidth = "none";
		if (this.element.offsetWidth > maximumWidth) {
			let low = 0;
			let high = path.length - 1;
			while (low < high) {
				const middle = Math.ceil((low + high) / 2);
				pathNode.data = this.truncatedInMiddle(path, middle);
				if (this.element.offsetWidth <= maximumWidth) {
					low = middle;
				} else {
					high = middle - 1;
				}
			}
			pathNode.data = this.truncatedInMiddle(path, low);
		}
		this.element.style.maxWidth = `${maximumWidth}px`;
	},

	truncatedInMiddle(text, length) {
		const headLength = Math.ceil(length / 2);
		return text.slice(0, headLength) + "…" + text.slice(text.length - (length - headLength));
	},

	// The link’s lines of text and its images. An inline link’s own boxes don’t cover the images in it.
	linkBoxes() {
		const images = Array.from(this.link.querySelectorAll("img, svg, video"), image => image.getBoundingClientRect());
		const boxes = [...this.link.getClientRects(), ...images.filter(box => box.height > this.maximumInlineImageHeight)];
		const visibleBoxes = boxes.filter(box => box.width > 0 && box.height > 0);
		return visibleBoxes.length > 0 ? visibleBoxes : [this.link.getBoundingClientRect()];
	},

	// Below the link’s lowest line or image, or above its highest when there’s no room below.
	// When there’s no room there either, as with a tall image, at the bottom of the window.
	position() {
		const boxes = this.linkBoxes();
		let box = boxes.reduce((lowest, candidate) => candidate.bottom > lowest.bottom ? candidate : lowest);

		const width = this.element.offsetWidth;
		const height = this.element.offsetHeight;
		const maximumTop = window.innerHeight - this.edgeInset - height;
		let top = box.bottom + this.gapBelow;
		if (top > maximumTop) {
			const highestBox = boxes.reduce((highest, candidate) => candidate.top < highest.top ? candidate : highest);
			top = highestBox.top - this.gapAbove - height;
			if (top >= this.edgeInset) {
				box = highestBox;
			} else {
				top = maximumTop;
			}
		}
		const maximumLeft = document.documentElement.clientWidth - this.edgeInset - width;
		const left = Math.max(this.edgeInset, Math.min(box.left + (box.width - width) / 2, maximumLeft));
		this.element.style.left = `${Math.round(left)}px`;
		this.element.style.top = `${Math.round(top)}px`;
	}
};

// The selection as an HTML fragment — links, bold, and so on included.
function selectedHTML() {
	var selection = window.getSelection();
	var container = document.createElement("div");
	for (var i = 0; i < selection.rangeCount; i++) {
		container.appendChild(selection.getRangeAt(i).cloneContents());
	}
	// Relative URLs would break outside this page.
	container.querySelectorAll("a[href]").forEach(function(anchor) {
		anchor.setAttribute("href", anchor.href);
	});
	// Images served from the timeline’s copy would break outside this page.
	container.querySelectorAll("img[data-nnw-src]").forEach(function(image) {
		image.setAttribute("src", image.getAttribute("data-nnw-src"));
		image.removeAttribute("data-nnw-src");
	});
	// A single-paragraph selection doesn't need its <p> wrapper.
	if (container.childNodes.length === 1 && container.firstChild.nodeName === "P") {
		return container.firstChild.innerHTML;
	}
	return container.innerHTML;
}

function postRenderProcessing() {
	scrollDetection();
	// The app shows the hovered link only when the theme doesn’t show it in a tooltip.
	if (document.documentElement.dataset.nnwShowLinkTooltips === "true") {
		linkTooltip.install();
	} else {
		linkHover();
	}
}
